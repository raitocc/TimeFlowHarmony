import { router } from '@kit.ArkUI';
import { SyncService } from '../common/utils/SyncService';
import { UserStore } from '../common/utils/UserStore';
import { HttpUtil } from '../common/utils/HttpUtil';
import { BusinessError } from '@kit.BasicServicesKit';

// ================= 📋 接口定义 =================

// 用户信息响应
interface UserInfoDTO {
  id: string;
  email: string;
  nickname: string;
}

// 修改昵称请求
interface UpdateNicknameDTO {
  nickname: string;
}

// 修改密码请求
interface UpdatePasswordDTO {
  old_password?: string;
  new_password?: string;
}

// ================= 🧩 自定义弹窗组件 =================

// 1. 修改昵称弹窗
@CustomDialog
struct NicknameEditDialog {
  controller: CustomDialogController;
  nickname: string = '';
  onConfirm: (value: string) => void = () => {
  };
  @State inputValue: string = '';

  aboutToAppear() {
    this.inputValue = this.nickname;
  }

  build() {
    Column() {
      Text('修改昵称')
        .fontSize(18).fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 }).width('100%')

      TextInput({ text: this.inputValue, placeholder: '请输入新昵称' })
        .height(48)
        .borderRadius(8)
        .backgroundColor('#F3F4F6')
        .onChange((value: string) => {
          this.inputValue = value;
        })
        .margin({ bottom: 24 })

      Row({ space: 12 }) {
        Button('取消')
          .onClick(() => this.controller.close())
          .backgroundColor('#F3F4F6').fontColor('#6B7280')
          .layoutWeight(1)

        Button('确定')
          .onClick(() => {
            this.onConfirm(this.inputValue);
            this.controller.close();
          })
          .backgroundColor('#673AB7').fontColor(Color.White)
          .layoutWeight(1)
      }
    }
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }
}

// 2. ✨ 新增：修改密码弹窗
@CustomDialog
struct PasswordEditDialog {
  controller: CustomDialogController;
  onConfirm: (oldPw: string, newPw: string) => void = () => {
  };
  @State oldPw: string = '';
  @State newPw: string = '';

  build() {
    Column() {
      Text('修改密码')
        .fontSize(18).fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 }).width('100%')

      Column({ space: 12 }) {
        TextInput({ placeholder: '旧密码' })
          .type(InputType.Password)
          .height(48)
          .borderRadius(8)
          .backgroundColor('#F3F4F6')
          .onChange((val) => this.oldPw = val)

        TextInput({ placeholder: '新密码' })
          .type(InputType.Password)
          .height(48)
          .borderRadius(8)
          .backgroundColor('#F3F4F6')
          .onChange((val) => this.newPw = val)
      }
      .margin({ bottom: 24 })

      Row({ space: 12 }) {
        Button('取消')
          .onClick(() => this.controller.close())
          .backgroundColor('#F3F4F6').fontColor('#6B7280')
          .layoutWeight(1)

        Button('提交')
          .onClick(() => {
            if (!this.oldPw || !this.newPw) {
              return;
            }
            this.onConfirm(this.oldPw, this.newPw);
            this.controller.close();
          })
          .backgroundColor('#673AB7').fontColor(Color.White)
          .layoutWeight(1)
      }
    }
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }
}

// ================= 🚀 主页面 =================

@Entry
@Component
struct UserPage {
  @StorageLink('token') currentToken: string = '';
  @State nickname: string = '加载中...';
  @State email: string = '';
  @State isSyncing: boolean = false;
  @State rotateAngle: number = 0;
  // 弹窗控制器
  nicknameDialogController: CustomDialogController | null = null;
  passwordDialogController: CustomDialogController | null = null;

  async aboutToAppear() {
    // 🚀 页面加载时自动拉取最新用户信息
    await this.loadUserInfo();
  }

  // === 🌐 网络请求逻辑 ===

  // 1. 获取用户信息
  async loadUserInfo() {
    try {
      // 对应后端 /user/info 接口
      const userInfo = await HttpUtil.get<UserInfoDTO>('/user/info');
      this.nickname = userInfo.nickname;
      this.email = userInfo.email;
    } catch (err) {
      console.error('Load user info failed', err);
      // 如果 Token 过期 HttpUtil 会抛错，这里可以做一个兜底显示
      this.nickname = '未登录';
    }
  }

  // 2. 修改昵称
  async updateNickname(newName: string) {
    if (!newName.trim()) {
      return;
    }
    try {
      const payload: UpdateNicknameDTO = { nickname: newName };
      await HttpUtil.post<string>('/user/update/nickname', payload);

      this.nickname = newName; // 乐观更新
      this.getUIContext().getPromptAction().showToast({ message: '昵称修改成功 ✨' });
    } catch (err) {
      const error = err as BusinessError;
      this.getUIContext().getPromptAction().showToast({ message: '修改失败: ' + error.message });
    }
  }

  // 3. 修改密码
  async updatePassword(oldPw: string, newPw: string) {
    try {
      const payload: UpdatePasswordDTO = { old_password: oldPw, new_password: newPw };
      await HttpUtil.post<string>('/user/update/password', payload);

      this.getUIContext().getPromptAction().showToast({ message: '密码修改成功，请重新登录 🔒' });

      // 密码修改后通常需要重新登录
      // await this.handleLogout(false); // false 表示不需要弹窗确认，直接退
    } catch (err) {
      const error = err as BusinessError;
      this.getUIContext().getPromptAction().showToast({ message: '修改失败: ' + error.message });
    }
  }

  // 4. 同步数据
  async handleSync() {
    if (this.isSyncing) {
      return;
    }
    this.isSyncing = true;

    animateTo({ duration: 1000, iterations: -1, curve: Curve.Linear }, () => {
      this.rotateAngle = 360;
    })

    try {
      const success = await SyncService.syncFull(this.getUIContext());
      if (success) {
        this.getUIContext().getPromptAction().showToast({ message: '同步成功 ✨' });
      }
    } catch (err) {
      console.error('Sync failed', err);
    } finally {
      this.isSyncing = false;
      this.rotateAngle = 0;
    }
  }

  // 5. 退出登录
  async handleLogout(needConfirm: boolean = true) {
    const logoutAction = async () => {
      await UserStore.setToken('');
      router.clear();
      router.replaceUrl({ url: 'pages/LoginPage' });
    };

    if (needConfirm) {
      AlertDialog.show({
        title: '退出登录',
        message: '确定要退出当前账号吗？本地未同步的数据可能会丢失。',
        primaryButton: {
          value: '取消', action: () => {
          }
        },
        secondaryButton: {
          value: '退出',
          fontColor: '#D32F2F',
          action: logoutAction
        }
      })
    } else {
      await logoutAction();
    }
  }

  // === 🎨 弹窗触发器 ===

  openNicknameDialog() {
    this.nicknameDialogController = new CustomDialogController({
      builder: NicknameEditDialog({
        nickname: this.nickname,
        onConfirm: (value: string): Promise<void> => this.updateNickname(value)
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true,
      customStyle: false
    });
    this.nicknameDialogController.open();
  }

  openPasswordDialog() {
    this.passwordDialogController = new CustomDialogController({
      builder: PasswordEditDialog({
        onConfirm: (oldPw, newPw): Promise<void> => this.updatePassword(oldPw, newPw)
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true,
      customStyle: false
    });
    this.passwordDialogController.open();
  }

  // === 📐 UI 构建 ===

  @Builder
  TopBar() {
    Row() {
      Button({ type: ButtonType.Normal }) {
        Text('‹').fontSize(32).fontColor('#374151').fontWeight(FontWeight.Lighter).offset({ y: -2 })
      }
      .width(40).height(40).backgroundColor(Color.Transparent)
      .onClick(() => router.back())

      Text('个人中心').fontSize(18).fontWeight(FontWeight.Medium).fontColor('#1F2937')

      Blank()

      // 占位，保持标题居中
      Row().width(40)
    }
    .width('100%')
    .padding({
      left: 12,
      right: 16,
      top: 8,
      bottom: 8
    })
    .backgroundColor(Color.White)
  }

  build() {
    Column() {
      this.TopBar()

      Column({ space: 24 }) {
        // 1. 用户信息卡片
        Column() {
          Row({ space: 16 }) {
            // ✨ 头像：使用 app_icon
            Image($r('app.media.app_icon'))
              .width(64).height(64)
              .borderRadius(16) // 圆角矩形更符合图标风格
              .backgroundColor('#E0E7FF')

            Column({ space: 8 }) {
              // 昵称 + 编辑图标
              Row({ space: 8 }) {
                Text(this.nickname)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2937')

                Text('✎')
                  .fontSize(16)
                  .fontColor('#9CA3AF')
                  .onClick(() => this.openNicknameDialog())
              }

              // 邮箱
              Text(this.email || '加载中...')
                .fontSize(14)
                .fontColor('#6B7280')
            }
            .alignItems(HorizontalAlign.Start)
            .justifyContent(FlexAlign.Center)
            .height(64)
          }
        }
        .width('100%')
        .padding(24)
        .backgroundColor(Color.White)
        .borderRadius(16)
        .shadow({ radius: 8, color: '#0A000000', offsetY: 4 })

        // 2. 功能菜单
        Column({ space: 1 }) {
          // (1) 同步数据
          Row() {
            Row({ space: 12 }) {
              Text('☁️').fontSize(20)
              Column() {
                Text('数据同步').fontSize(16).fontColor('#374151')
                Text('点击上传本地记录').fontSize(12).fontColor('#9CA3AF')
              }.alignItems(HorizontalAlign.Start)
            }

            Blank()

            Button({ type: ButtonType.Circle }) {
              Text('↻')
                .fontSize(20)
                .fontColor('#673AB7')
                .rotate({ angle: this.rotateAngle })
                .animation({ duration: 1000, iterations: -1, curve: Curve.Linear })
            }
            .width(40).height(40)
            .backgroundColor('#F3F4F6')
            .onClick(() => this.handleSync())
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius({ topLeft: 16, topRight: 16 })
          .onClick(() => this.handleSync())

          Divider().color('#F9FAFB')

          // (2) 修改密码
          Row() {
            Row({ space: 12 }) {
              Text('🔒').fontSize(20)
              Text('修改密码').fontSize(16).fontColor('#374151')
            }

            Blank()

            Text('›').fontSize(20).fontColor('#D1D5DB')
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius({ bottomLeft: 16, bottomRight: 16 })
          // ✨ 绑定点击事件到弹窗
          .onClick(() => this.openPasswordDialog())
        }
        .shadow({ radius: 8, color: '#0A000000', offsetY: 4 })
        .borderRadius(16)

        Blank()
        // 3. 退出登录按钮
        Button('退出登录')
          .width('100%')
          .height(50)
          .backgroundColor('#FEE2E2')
          .fontColor('#DC2626')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .borderRadius(12)
          .onClick(() => this.handleLogout())
      }
      .width('100%')
      .padding(20)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FC')
  }
}