import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0x0000;
const TAG: string = 'FocusTimer';

/** 计时模式：专注 / 休息 */
enum TimerMode {
  Focus = 0,
  Break = 1
}

@Entry
@Component
struct Index {
  /** 当前模式 */
  @State mode: TimerMode = TimerMode.Focus;
  /** 专注时长（分钟），三档可选：15 / 25 / 45 */
  @State focusMinutes: number = 25;
  /** 休息时长（分钟），固定 5 分钟 */
  private breakMinutes: number = 5;
  /** 当前一轮的总秒数 */
  @State totalSeconds: number = 25 * 60;
  /** 剩余秒数 */
  @State remainingSeconds: number = 25 * 60;
  /** 是否正在计时 */
  @State isRunning: boolean = false;
  /** 今日已完成的番茄数 */
  @State completedToday: number = 0;

  private timerId: number = -1;
  private prefStore: preferences.Preferences | null = null;
  private static readonly PREF_NAME: string = 'focus_timer_store';
  private static readonly KEY_COUNT: string = 'completed_count';
  private static readonly KEY_DATE: string = 'completed_date';
  private static readonly KEY_FOCUS_MINUTES: string = 'focus_minutes';

  aboutToAppear(): void {
    this.loadPreferences();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  /** 生成今天的日期键，例如 2026-12-2 */
  private todayKey(): string {
    const now: Date = new Date();
    return `${now.getFullYear()}-${now.getMonth() + 1}-${now.getDate()}`;
  }

  /** 从 Preferences 读取今日番茄数与上次选择的专注时长 */
  private async loadPreferences(): Promise<void> {
    try {
      const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
      this.prefStore = await preferences.getPreferences(context, Index.PREF_NAME);
      const savedDate: string = await this.prefStore.get(Index.KEY_DATE, '') as string;
      if (savedDate === this.todayKey()) {
        this.completedToday = await this.prefStore.get(Index.KEY_COUNT, 0) as number;
      } else {
        // 跨天后计数清零，并写回新日期
        this.completedToday = 0;
        await this.prefStore.put(Index.KEY_DATE, this.todayKey());
        await this.prefStore.put(Index.KEY_COUNT, 0);
        await this.prefStore.flush();
      }
      const savedMinutes: number = await this.prefStore.get(Index.KEY_FOCUS_MINUTES, 25) as number;
      if (savedMinutes === 15 || savedMinutes === 25 || savedMinutes === 45) {
        this.focusMinutes = savedMinutes;
        if (this.mode === TimerMode.Focus && !this.isRunning) {
          this.totalSeconds = this.focusMinutes * 60;
          this.remainingSeconds = this.totalSeconds;
        }
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to load preferences. Cause: %{public}s', JSON.stringify(err));
    }
  }

  /** 把今日番茄数与专注时长写入 Preferences */
  private async savePreferences(): Promise<void> {
    if (this.prefStore === null) {
      return;
    }
    try {
      await this.prefStore.put(Index.KEY_DATE, this.todayKey());
      await this.prefStore.put(Index.KEY_COUNT, this.completedToday);
      await this.prefStore.put(Index.KEY_FOCUS_MINUTES, this.focusMinutes);
      await this.prefStore.flush();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to save preferences. Cause: %{public}s', JSON.stringify(err));
    }
  }

  /** 当前模式一轮的总秒数 */
  private durationOf(mode: TimerMode): number {
    return (mode === TimerMode.Focus ? this.focusMinutes : this.breakMinutes) * 60;
  }

  /** 切换模式（切换后自动停表并重置到该模式的完整时长） */
  private switchMode(mode: TimerMode): void {
    this.stopTimer();
    this.mode = mode;
    this.totalSeconds = this.durationOf(mode);
    this.remainingSeconds = this.totalSeconds;
  }

  /** 选择专注时长（仅在专注模式下生效，切换后重置计时） */
  private selectFocusMinutes(minutes: number): void {
    this.focusMinutes = minutes;
    if (this.mode === TimerMode.Focus) {
      this.stopTimer();
      this.totalSeconds = this.durationOf(TimerMode.Focus);
      this.remainingSeconds = this.totalSeconds;
    }
    this.savePreferences();
  }

  private startTimer(): void {
    if (this.isRunning) {
      return;
    }
    this.isRunning = true;
    this.timerId = setInterval(() => {
      if (this.remainingSeconds > 0) {
        this.remainingSeconds -= 1;
      }
      if (this.remainingSeconds <= 0) {
        this.onRoundFinished();
      }
    }, 1000);
  }

  private pauseTimer(): void {
    this.stopTimer();
  }

  private stopTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    this.isRunning = false;
  }

  private resetTimer(): void {
    this.stopTimer();
    this.totalSeconds = this.durationOf(this.mode);
    this.remainingSeconds = this.totalSeconds;
  }

  /** 一轮结束：专注完成则番茄 +1 并切到休息；休息结束切回专注。结束后停表等待用户开始下一轮 */
  private onRoundFinished(): void {
    this.stopTimer();
    if (this.mode === TimerMode.Focus) {
      this.completedToday += 1;
      this.savePreferences();
      this.switchMode(TimerMode.Break);
    } else {
      this.switchMode(TimerMode.Focus);
    }
  }

  /** 秒数格式化为 mm:ss */
  private formatTime(totalSeconds: number): string {
    const minutes: number = Math.floor(totalSeconds / 60);
    const seconds: number = totalSeconds % 60;
    const mm: string = minutes < 10 ? `0${minutes}` : `${minutes}`;
    const ss: string = seconds < 10 ? `0${seconds}` : `${seconds}`;
    return `${mm}:${ss}`;
  }

  private modeColor(): ResourceColor {
    return this.mode === TimerMode.Focus ? $r('app.color.focus_color') : $r('app.color.break_color');
  }

  @Builder
  ModeTab(label: ResourceStr, target: TimerMode) {
    Button(label)
      .type(ButtonType.Capsule)
      .fontSize(16)
      .fontColor(this.mode === target ? $r('app.color.on_accent') : $r('app.color.text_primary'))
      .backgroundColor(this.mode === target ? this.modeColor() : $r('app.color.chip_background'))
      .padding({ left: 28, right: 28, top: 8, bottom: 8 })
      .onClick(() => {
        this.switchMode(target);
      })
  }

  @Builder
  DurationChip(minutes: number) {
    Button(`${minutes} 分钟`)
      .type(ButtonType.Capsule)
      .fontSize(14)
      .fontColor(this.focusMinutes === minutes ? $r('app.color.on_accent') : $r('app.color.text_primary'))
      .backgroundColor(this.focusMinutes === minutes ? $r('app.color.focus_color') : $r('app.color.chip_background'))
      .padding({ left: 16, right: 16, top: 6, bottom: 6 })
      .onClick(() => {
        this.selectFocusMinutes(minutes);
      })
  }

  build() {
    Column() {
      Text($r('app.string.page_title'))
        .fontSize($r('app.float.title_font_size'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 24, bottom: 4 })

      Text(this.mode === TimerMode.Focus ? $r('app.string.mode_focus_hint') : $r('app.string.mode_break_hint'))
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .margin({ bottom: 20 })

      // 模式切换
      Row({ space: 12 }) {
        this.ModeTab($r('app.string.mode_focus'), TimerMode.Focus)
        this.ModeTab($r('app.string.mode_break'), TimerMode.Break)
      }
      .margin({ bottom: 32 })

      // 圆形进度 + 剩余时间
      Stack({ alignContent: Alignment.Center }) {
        Progress({
          value: this.totalSeconds - this.remainingSeconds,
          total: this.totalSeconds,
          type: ProgressType.Ring
        })
          .width(260)
          .height(260)
          .color(this.modeColor())
          .backgroundColor($r('app.color.ring_track'))
          .style({ strokeWidth: 14 })

        Column() {
          Text(this.formatTime(this.remainingSeconds))
            .fontSize($r('app.float.timer_font_size'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
          Text(this.mode === TimerMode.Focus ? $r('app.string.mode_focus') : $r('app.string.mode_break'))
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: 6 })
        }
      }
      .margin({ bottom: 32 })

      // 控制按钮
      Row({ space: 16 }) {
        Button(this.isRunning ? $r('app.string.btn_pause') : $r('app.string.btn_start'))
          .type(ButtonType.Capsule)
          .fontSize(18)
          .fontColor($r('app.color.on_accent'))
          .backgroundColor(this.modeColor())
          .padding({ left: 40, right: 40, top: 12, bottom: 12 })
          .onClick(() => {
            if (this.isRunning) {
              this.pauseTimer();
            } else {
              this.startTimer();
            }
          })

        Button($r('app.string.btn_reset'))
          .type(ButtonType.Capsule)
          .fontSize(18)
          .fontColor($r('app.color.text_primary'))
          .backgroundColor($r('app.color.chip_background'))
          .padding({ left: 32, right: 32, top: 12, bottom: 12 })
          .onClick(() => {
            this.resetTimer();
          })
      }
      .margin({ bottom: 28 })

      // 专注时长选择
      Text($r('app.string.focus_duration_label'))
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .margin({ bottom: 10 })

      Row({ space: 10 }) {
        this.DurationChip(15)
        this.DurationChip(25)
        this.DurationChip(45)
      }
      .margin({ bottom: 32 })

      // 今日统计
      Row({ space: 6 }) {
        Text($r('app.string.today_prefix'))
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
        Text(`${this.completedToday}`)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.focus_color'))
        Text($r('app.string.today_suffix'))
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .padding({ left: 24, right: 24 })
  }
}
