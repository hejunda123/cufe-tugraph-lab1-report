#!/bin/bash
# 专业综合实践 实验1：TuGraph 部署与启动脚本（WSL2 / Ubuntu 22.04 实测通过）
# 用法：sudo bash deploy.sh
set -e

TG_VERSION=4.5.2
DEB="/mnt/d/wsl-tugraph/tugraph-${TG_VERSION}-1.x86_64.deb"
GFORTRAN_DEB="/mnt/d/wsl-tugraph/libgfortran4.deb"
DATA_DIR=/var/lib/lgraph/data
CFG=/usr/local/etc/lgraph.json

echo "== 1. 安装 TuGraph ${TG_VERSION} =="
dpkg -i "$DEB"

echo "== 2. 注册动态库搜索路径 =="
echo /usr/local/lib64/lgraph > /etc/ld.so.conf.d/tugraph.conf
ldconfig

echo "== 3. 补齐 libgfortran4（libvsag.so 需要 GFORTRAN_7）=="
if [ -f "$GFORTRAN_DEB" ]; then
    mkdir -p /tmp/lgf
    dpkg-deb -x "$GFORTRAN_DEB" /tmp/lgf
    cp -a /tmp/lgf/usr/lib/x86_64-linux-gnu/libgfortran.so.4* /usr/local/lib64/lgraph/
    ldconfig
fi

echo "== 4. 切换到旧版 Web 前端（新版前端依赖 7001 API，deb 未提供）=="
python3 - <<'PY'
import json
p = '/usr/local/etc/lgraph.json'
d = json.load(open(p))
d['web'] = '/usr/local/share/lgraph/resource'
json.dump(d, open(p, 'w'), indent=4)
print('web =', d['web'])
PY

echo "== 5. 启动服务 =="
lgraph_server -c "$CFG" -d start
sleep 6

echo "== 6. 校验 =="
ss -ltn | grep -E '7070|7687|9090'
echo "Web UI: http://localhost:7070  (admin / 73@TuGraph，首次登录需改密)"
