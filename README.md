# 无 Xcode 出 IPA 的办法（GitHub 云端编译）

1. GitHub 新建一个仓库，把本包所有文件传上去（包括 .github 文件夹）。
2. 仓库页 Actions 标签，点 Build unsigned IPA，Run workflow。
3. 跑完在该次运行页底部 Artifacts 下载 FrostedWatermark-unsigned-ipa，里面是未签名 IPA。
4. 用你自己的签名方式签名安装（Sideloadly / AltStore / 证书签名工具均可）。

不想折腾 GitHub 的话，在线版添加到主屏幕也能当 App 用。
