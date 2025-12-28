FROM docker.1ms.run/library/python:3.11

WORKDIR /app

# 删掉COPY packages/这行（不用离线包了）
# COPY packages/ /app/packages/

COPY requirements.txt .

# 改用在线安装（加清华源加速，Linux系统能自动下载适配的依赖）
RUN pip install -i https://pypi.tuna.tsinghua.edu.cn/simple -r requirements.txt

COPY docker1.py .

CMD ["python", "docker1.py"]