# Docker容器化接口自动化测试项目完整教程（含问题解决方案）

# 一、教程概述

本教程针对接口自动化测试项目的Docker容器化需求，详细讲解从Docker环境准备、Python 3.11镜像拉取、项目构建，到镜像打包分发、他人运行的全流程。重点解决网络拦截导致的镜像拉取失败、Windows与Linux依赖不兼容、镜像构建报错等实际问题，最终实现项目“一次构建，多环境一致运行”的目标。

适用人群：测试工程师、开发人员（需将接口自动化测试脚本容器化部署/分发）

核心目标：无需复杂环境配置，让测试脚本在任意支持Docker的机器上稳定运行

# 二、前置准备

## 2.1 本地环境要求

- 操作系统：Windows 10/11（本教程以Windows为例，Mac/Linux操作类似）

- 已安装：Docker Desktop（Windows/Mac）或Docker Engine（Linux）

- 项目文件：接口自动化测试脚本（如docker1.py）、依赖清单（requirements.txt，示例内容：requests==2.31.0）

## 2.2 Docker安装步骤（Windows）

1. 下载Docker Desktop：访问[Docker官网](https://www.docker.com/products/docker-desktop/)，下载对应系统的安装包

2. 安装操作：双击安装包，默认勾选“Use WSL 2 instead of Hyper-V”，点击“Next”直至安装完成

3. 启动验证：安装完成后启动Docker，等待状态栏显示“Running”（首次启动可能较慢，需耐心等待）

# 三、核心步骤：项目Docker容器化

## 3.1 第一步：解决镜像拉取问题（核心难点）

问题背景：直接拉取Docker官方Python镜像时，因网络拦截会出现“TLS handshake timeout”“权限不足”等报错，需改用国内可访问的镜像源。

### 3.1.1 配置国内镜像加速源

1. 打开Docker Desktop，点击右上角⚙️（设置）

2. 选择左侧“Docker Engine”，将配置修改为以下内容（使用1ms.run国内镜像源，无需授权）：
        `{
  "registry-mirrors": ["https://docker.1ms.run"],
  "experimental": false,
  "features": {
    "buildkit": true
  },
  "ipv6": false
}`

3. 点击“Apply & Restart”，等待Docker重启完成

### 3.1.2 拉取Python 3.11镜像

1. 打开终端（Windows推荐使用MINGW64或CMD），切换到项目目录（示例：E:\pythonProject\test_docker）：
        `cd /d E:\pythonProject\test_docker`

2. 执行拉取命令（自动走配置的国内镜像源）：
        `docker pull docker.1ms.run/library/python:3.11`

3. 验证拉取成功：执行以下命令，若能看到对应镜像则说明成功：
        `docker images`
        成功输出示例：
        `IMAGE                                ID             SIZE
docker.1ms.run/library/python:3.11   ddc4560e6e69   1.61GB`

### 3.1.3 常见拉取问题解决方案

- 报错“TLS handshake timeout”：网络仍拦截镜像源，改用“手机热点”或“家用网络”重试

- 报错“401 Unauthorized”：镜像源需要授权，切换为1ms.run、docker.xuanyuan.me等无授权镜像源

- 报错“no such host”：DNS解析失败，检查网络是否能正常访问互联网，或重新配置镜像源

## 3.2 第二步：编写Dockerfile（项目构建配置）

Dockerfile用于定义镜像构建规则，需解决“Windows依赖与Linux容器不兼容”问题（采用在线安装Linux版本依赖）；若项目为完整文件夹形式，需调整文件复制逻辑，确保整个项目目录被完整拷贝到容器内。

### 3.2.1 编写Dockerfile（适配完整项目文件夹）

在项目目录下新建文件“Dockerfile”（无后缀名），内容如下（已适配完整项目文件夹场景）：

```Plain Text

# 基于拉取成功的Python 3.11镜像构建
FROM docker.1ms.run/library/python:3.11

# 设置容器内工作目录（类似本地文件夹）
WORKDIR /app

# 复制依赖清单到容器内
COPY requirements.txt .

# 在线安装Linux版本依赖（使用清华源加速，避免依赖兼容问题）
RUN pip install -i https://pypi.tuna.tsinghua.edu.cn/simple -r requirements.txt

# 核心修改：复制完整项目文件夹到容器内（替换原单一文件复制）
# 格式：COPY 本地文件夹名/ 容器内目标路径/（末尾/不可省略，确保文件夹整体复制）
COPY 项目文件夹名/ /app/

# 容器启动时执行的命令（需指定文件夹内的入口脚本路径）
# 示例：若入口脚本为项目文件夹内的main.py，路径为/app/main.py
CMD ["python", "/app/main.py"]
```

```Plain Text

# 基于拉取成功的Python 3.11镜像构建
FROM docker.1ms.run/library/python:3.11

# 设置容器内工作目录（类似本地文件夹）
WORKDIR /app

# 复制依赖清单到容器内
COPY requirements.txt .

# 在线安装Linux版本依赖（使用清华源加速，避免依赖兼容问题）
RUN pip install -i https://pypi.tuna.tsinghua.edu.cn/simple -r requirements.txt

# 核心修改：复制完整项目文件夹到容器内（替换原单一文件复制）
# 格式：COPY 本地文件夹名/ 容器内目标路径/（末尾/不可省略，确保文件夹整体复制）
COPY 项目文件夹名/ /app/

# 容器启动时执行的命令（需指定文件夹内的入口脚本路径）
# 示例：若入口脚本为项目文件夹内的main.py，路径为/app/main.py
CMD ["python", "/app/main.py"]
```

### 3.2.2 Dockerfile关键说明

- FROM：指定基础镜像（必须是拉取成功的镜像地址，确保与本地镜像一致）

- WORKDIR：设置工作目录，后续命令均在此目录下执行

- RUN pip install：使用清华源在线安装，自动下载适配Linux的依赖包，解决Windows依赖不兼容问题

- CMD：定义容器启动后默认执行的命令（需指定项目文件夹内的入口脚本完整路径，如/app/main.py）

## 3.3 第三步：构建项目镜像

通过Dockerfile构建包含测试脚本、依赖的自定义镜像。

1. 确保终端处于项目目录下，执行构建命令（-t指定镜像名：test-auto:v1，.表示当前目录的Dockerfile）：
       `docker build -t test-auto:v1 .`

2. 验证构建成功：执行`docker images`，若能看到“test-auto:v1”镜像则说明成功

### 3.3.1 常见构建问题解决方案

- 报错“failed to resolve source metadata for xxx”：Dockerfile中FROM的镜像地址错误，核对是否与拉取的镜像地址一致

- 报错“Could not find a version that satisfies the requirement xxx”：依赖包版本不兼容或为Windows版本，改用在线安装方式（本教程已默认配置）

- 报错“permission denied”：Linux/Mac系统需在命令前加`sudo`

## 3.4 第四步：本地运行容器验证

构建完成后，运行容器验证测试脚本是否能正常执行。

1. 执行运行命令：`docker run test-auto:v1`

2. 验证成功：终端输出测试脚本的运行结果（如“✅ 接口自动化测试通过！”），说明容器化运行正常

# 四、镜像分发与他人运行

将构建好的镜像打包为tar文件分发，他人无需配置环境，仅需安装Docker即可运行。

## 4.1 第一步：打包镜像为tar文件

1. 在项目目录下执行打包命令（将test-auto:v1镜像导出为tar文件）：
        `docker save -o test-auto-v1.tar test-auto:v1`

2. 验证打包成功：项目目录下会生成“test-auto-v1.tar”文件（大小约1.7GB）

## 4.2 第二步：分发tar文件

选择以下任意方式将tar文件发给他人：

- 网盘：上传到百度网盘/阿里云盘，生成分享链接+提取码

- 移动存储：拷贝到U盘/移动硬盘，直接传输

- 在线传输：文件≤200MB可通过微信/邮件发送，超过则优先用网盘

## 4.3 第三步：他人运行步骤（傻瓜式指南）

他人无需安装Python，仅需安装Docker，按以下步骤操作即可运行。

### 4.3.1 前置：安装Docker

- Windows/Mac：下载Docker Desktop并安装，启动至状态栏显示“Running”

- Linux：执行命令安装：`sudo apt install docker.io`（Ubuntu/Debian），启动：`sudo systemctl start docker`

### 4.3.2 核心运行步骤

#### 场景1：Windows系统

1. 将收到的“test-auto-v1.tar”放到桌面（避免路径含中文/空格）

2. 按下Win+R，输入cmd打开终端，切换到桌面目录：
`cd /d %USERPROFILE%\Desktop`

3. 导入镜像：
       `docker load -i test-auto-v1.tar`
        成功提示：`Loaded image: test-auto:v1`

4. 运行容器（自动执行测试脚本）：
        `docker run test-auto:v1`

5. 查看结果：终端输出测试脚本的运行结果，完成验证

#### 场景2：Mac/Linux系统

1. 将“test-auto-v1.tar”放到桌面

2. 打开终端，切换到桌面目录：
        `cd ~/Desktop`

3. 导入镜像（Linux需加sudo）：
        `# Mac
docker load -i test-auto-v1.tar

# Linux
sudo docker load -i test-auto-v1.tar`

4. 运行容器（Linux需加sudo）：
`# Mac
docker run test-auto:v1

# Linux
sudo docker run test-auto:v1`

5. 查看结果：终端输出测试脚本的运行结果

### 4.3.3 他人常见问题解决方案

- 报错“docker: command not found”：Docker未安装或未启动，重新安装并启动Docker

- 报错“invalid tar header”：tar包下载中断或损坏，重新获取完整的tar文件

- Linux权限报错“permission denied”：所有docker命令前加`sudo`

- Docker启动慢/卡住：Windows重启电脑，或在Docker设置中调大内存（Resources→Advanced）

# 五、关键知识点总结

- Docker核心价值：打包完整运行环境（系统+Python+依赖+脚本），实现“一次构建，多环境一致运行”

- 镜像与容器关系：镜像是“静态模板”，容器是“镜像的运行实例”（类比：镜像=安装包，容器=运行中的软件）

- 依赖兼容问题：Windows的.whl依赖包无法在Linux容器中使用，需在线安装Linux版本依赖

- 分发核心逻辑：tar镜像包包含完整环境，他人无需装Python，仅需Docker即可运行

# 六、常见问题汇总（全流程避坑）

|报错信息|核心原因|解决方案|
|---|---|---|
|TLS handshake timeout|网络拦截镜像源的HTTPS连接|切换手机热点/家用网络，或配置国内无拦截镜像源|
|401 Unauthorized|镜像源需要授权，普通用户无访问权限|切换为1ms.run、docker.xuanyuan.me等无授权镜像源|
|Could not find a version that satisfies the requirement xxx|依赖包为Windows版本，与Linux容器不兼容|改用在线安装方式，通过清华源下载Linux版本依赖|
|failed to resolve source metadata for xxx|Dockerfile中FROM的镜像地址与本地拉取的不一致|核对本地镜像地址，修改Dockerfile的FROM语句|
|docker: command not found|未安装Docker或Docker未启动|安装Docker并启动，确保状态栏显示“Running”|
> （注：文档部分内容可能由 AI 生成）