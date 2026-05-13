import { photoAccessHelper, MovingPhotoView, MovingPhotoViewController } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';

async function buildFileUriFromRawfile(context: common.UIAbilityContext, rawFileName: string): Promise<string> {
  const rawFileContent = await context.resourceManager.getRawFileContent(rawFileName);
  const localFilePath = `${context.filesDir}/${rawFileName}`;
  const localFile = fs.openSync(localFilePath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
  fs.writeSync(localFile.fd, rawFileContent.buffer as ArrayBuffer);
  fs.closeSync(localFile);
  return `file://${context.abilityInfo.bundleName}${localFilePath}`;
}

@Entry
@Component
struct Index {
  @State src: photoAccessHelper.MovingPhoto | undefined = undefined
  @State isMuted: boolean = false
  imageUri: string = ''
  videoUri: string =''
  controller: MovingPhotoViewController = new MovingPhotoViewController();
  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.src) {
        MovingPhotoView({
          movingPhoto: this.src,
          controller: this.controller
        })
        // 是否静音播放，此处由按钮控制，默认值为false非静音播放。
          .muted(this.isMuted)
          // 视频显示模式，默认值为Cover。
          .objectFit(ImageFit.Cover)
          // 播放时触发。
          .onStart(() => {
            console.info('onStart');
          })
          // 播放结束触发。
          .onFinish(() => {
            console.info('onFinish');
          })
          // 播放停止触发。
          .onStop(() => {
            console.info('onStop')
          })
          // 出现错误触发。
          .onError(() => {
            console.error('onError');
          })

        Row() {
          // 按钮：开始播放。
          Button('start')
            .onClick(() => {
              this.controller.startPlayback()
            })
            .margin(5)
          // 按钮：停止播放。
          Button('stop')
            .onClick(() => {
              this.controller.stopPlayback()
            })
            .margin(5)

          SaveButton() // 创建安全控件按钮。
            .onClick(async (event, result: SaveButtonOnClickResult) => {
              if (result == SaveButtonOnClickResult.SUCCESS) {
                try {
                  let context: Context = this.getUIContext().getHostContext() as common.UIAbilityContext;
                  let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

                  let assetChangeRequest: photoAccessHelper.MediaAssetChangeRequest = photoAccessHelper.MediaAssetChangeRequest.createAssetRequest(context, photoAccessHelper.PhotoType.IMAGE, "jpg", {
                    title: "moving_photo",
                    subtype: photoAccessHelper.PhotoSubtype.MOVING_PHOTO
                  });
                  assetChangeRequest.addResource(photoAccessHelper.ResourceType.IMAGE_RESOURCE, this.imageUri);
                  assetChangeRequest.addResource(photoAccessHelper.ResourceType.VIDEO_RESOURCE, this.videoUri);
                  await phAccessHelper.applyChanges(assetChangeRequest);
                  console.info('create moving photo successfully, uri: ' + assetChangeRequest.getAsset().uri);
                } catch (err) {
                  console.error(`create moving photo failed with error: ${err.code}, ${err.message}`);
                }
              } else {
                console.error('SaveButtonOnClickResult create moving photo failed');
              }
            })
        }
        .alignItems(VerticalAlign.Center)
        .justifyContent(FlexAlign.Center)
        .height('15%')
      }
    }
  }

  async aboutToAppear() {
    try {
      let context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.imageUri = await buildFileUriFromRawfile(context, 'detail-1725913592.jpg');
      this.videoUri = await buildFileUriFromRawfile(context, 'detail-livephoto-1725913592.mp4');
      this.src = await photoAccessHelper.MediaAssetManager.loadMovingPhoto(context, this.imageUri, this.videoUri);
      console.info('load moving photo successfully');
    } catch (err) {
      console.error(`load moving photo failed with error: ${err.code}, ${err.message}`);
    }
  }
}