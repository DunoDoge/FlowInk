import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';

/**
 * 录音与音视频回放（任务 7.4、7.5）。录音用 AVRecorder 写成 AAC 的 .m4a 文件；
 * 回放用 AVPlayer。需要系统能力与麦克风权限，只能在设备上验证。
 */

/** 录音器。同一时刻只允许一个录音在跑。 */
export class AudioRecorder {
  private recorder: media.AVRecorder | null = null;
  private startedAt: number = 0;
  private recording: boolean = false;

  /** 是否正在录音。 */
  isRecording(): boolean {
    return this.recording;
  }

  /** 已录制的时长，毫秒。 */
  elapsedMillis(): number {
    return this.recording ? Date.now() - this.startedAt : 0;
  }

  /**
   * 开始录音，写入给定路径（扩展名用 .m4a）。
   * @returns 是否成功开始
   */
  async start(filePath: string): Promise<boolean> {
    if (this.recording) {
      return false;
    }
    try {
      const recorder = await media.createAVRecorder();
      const profile: media.AVRecorderProfile = {
        audioBitrate: 12200,
        audioChannels: 1,
        audioCodec: media.CodecMimeType.AUDIO_AMR_NB,
        audioSampleRate: 8000,
        fileFormat: media.ContainerFormatType.CFT_AMR,
      };
      const config: media.AVRecorderConfig = {
        audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
        profile: profile,
        url: `fd://${fileIo.openSync(filePath, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE).fd}`,
      };
      recorder.on('stateChange', () => {
      });
      await recorder.prepare(config);
      await recorder.start();
      this.recorder = recorder;
      this.startedAt = Date.now();
      this.recording = true;
      return true;
    } catch (error) {
      this.recording = false;
      return false;
    }
  }

  /** 停止录音，返回时长（毫秒）；没有在录音时返回 0。 */
  async stop(): Promise<number> {
    if (!this.recording || this.recorder === null) {
      return 0;
    }
    const duration = this.elapsedMillis();
    try {
      await this.recorder.stop();
      await this.recorder.release();
    } catch (error) {
      // 停止失败也按已录制的时长返回
    }
    this.recorder = null;
    this.recording = false;
    return duration;
  }

  /** 放弃录音（出错或页面离开时）。 */
  async cancel(): Promise<void> {
    await this.stop();
  }
}

/** 正在播放的媒体。 */
export class MediaPlayer {
  private player: media.AVPlayer | null = null;
  private playing: boolean = false;

  /** 是否正在播放。 */
  isPlaying(): boolean {
    return this.playing;
  }

  /** 播放一个本地文件；已经打开过的会先释放。 */
  async play(filePath: string): Promise<boolean> {
    await this.stop();
    try {
      const player = await media.createAVPlayer();
      player.on('stateChange', (state: string) => {
        if (state === 'completed' || state === 'stopped' || state === 'released') {
          this.playing = false;
        }
      });
      player.url = `file://${filePath}`;
      await player.prepare();
      await player.play();
      this.player = player;
      this.playing = true;
      return true;
    } catch (error) {
      this.playing = false;
      return false;
    }
  }

  /** 停止并释放播放器。 */
  async stop(): Promise<void> {
    if (this.player !== null) {
      try {
        await this.player.stop();
        await this.player.release();
      } catch (error) {
        // 已经停止时忽略
      }
      this.player = null;
    }
    this.playing = false;
  }
}
