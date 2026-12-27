# Marknote AppImage

从 [bakamake/marknote](https://github.com/bakamake/marknote)（KDE Marknote 加上行内公式渲染）源码构建，用 [Anylinux-AppImages](https://github.com/pkgforge-dev/Anylinux-AppImages) 的 quick-sharun 打包。

在已配置 `archbox` 的环境中执行：

```sh
./build-marknote.sh
```

产物生成在本目录。AppImage 作为 GitHub Release 附件发布，不加入 Git 仓库。
