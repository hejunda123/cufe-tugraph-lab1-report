# 专业综合实践 · 实验1 图数据库 TuGraph 实验报告

| 项目 | 内容 |
| --- | --- |
| 课程 | 专业综合实践（2026 秋） |
| 实验 | 实验1 图数据库 TuGraph 简介 |
| 姓名 | 何俊达 |
| 学号 | 2023312345 |
| 学院 | 中央财经大学 信息学院 |
| 完成日期 | 2026-11-29 |

---

## 一、实验目的

1. 掌握 TuGraph 图数据库的安装部署与启动，能够登录 Web 管理界面；
2. 掌握属性图建模方法（顶点标签 / 关系标签 / 属性），完成 CSV 数据的建模与批量导入；
3. 熟练使用 Cypher 完成增、删、改、查，并能自行设计聚合查询解决实际问题。

## 二、实验环境与部署方案

| 项目 | 说明 |
| --- | --- |
| 宿主机 | Windows 11（10.0.26200），x64 |
| 数据库运行环境 | WSL2 + Ubuntu 22.04.5 LTS（x86_64） |
| 数据库 | TuGraph 4.5.2（官方 deb 安装包） |
| 客户端 | Microsoft Edge + TuGraph Web UI（`http://localhost:7070`） |
| 连接协议 | Web UI 7070 / Bolt 7687 / RPC 9090 |

### 2.1 为什么选择本地 deb 部署

课件给出两种启动方式：阿里云计算巢免费试用、本机 Docker。本次实验两种方式均不可用，因此改为**在本地 Linux 环境（WSL2 + 官方 deb）单机部署**，它同样提供 7070 Web 管理界面与 7687 Bolt 端口，与容器部署的功能一致。

1. **Docker 方式不可用**：本机未安装 Docker Desktop，而当前账户不是管理员账户，无法完成 Docker Desktop + WSL2 后端所需的安装与重启；
2. **计算巢试用不可用**：计算巢 TuGraph 试用实例要求账号完成实名认证，当前账号未实名，创建实例时被拦截；
3. **deb 单机部署可行**：WSL2 已随系统提供（WSL 2.7.10 / 内核 6.18.33），可直接导入 Ubuntu 发行版，TuGraph 官方提供 `.deb` 包，无需容器即可运行。

### 2.2 安装与启动步骤

```bash
# 1) 导入 Ubuntu 22.04 根文件系统作为 WSL 发行版（无需管理员权限）
wsl --import tugraph D:\wsl-tugraph\distro D:\wsl-tugraph\ubuntu-jammy.tar.gz --version 2

# 2) 安装 TuGraph 4.5.2 官方 deb
dpkg -i /mnt/d/wsl-tugraph/tugraph-4.5.2-1.x86_64.deb

# 3) 注册动态库搜索路径
#    deb 把 liblgraph.so / libvsag.so 放在 /usr/local/lib64/lgraph，
#    但未写入 ld 配置，直接运行会报 libvsag.so: cannot open shared object file
echo /usr/local/lib64/lgraph > /etc/ld.so.conf.d/tugraph.conf && ldconfig

# 4) 补齐 libgfortran4
#    libvsag.so 依赖 GFORTRAN_7 符号版本，Ubuntu 22.04 只自带 libgfortran5（GFORTRAN_8~12）
dpkg-deb -x libgfortran4_7.4.0-8ubuntu1_amd64.deb /tmp/lgf
cp -a /tmp/lgf/usr/lib/x86_64-linux-gnu/libgfortran.so.4* /usr/local/lib64/lgraph/
ldconfig

# 5) 启动服务
lgraph_server -c /usr/local/etc/lgraph.json -d start
```

启动成功的判据：进程存在，且 7070 / 7687 / 9090 三个端口处于监听状态，日志输出 `Server started.`：

```text
[INFO] Listening for RPC on port 9090
[INFO] Listening for REST on port 7070
[INFO] bolt server run
[INFO] Server started.
```

### 2.3 系统登录

浏览器访问 `http://localhost:7070`，进入 TuGraph 登录页（图 1）。默认账号 `admin` / 默认密码 `73@TuGraph`，首次登录会强制修改密码（图 2），修改后重新登录进入查询工作台（图 3）。

![图1 系统登录界面](docs/images/01_login.png)

*图 1　TuGraph 系统登录界面*

![图2 首次登录强制修改密码](docs/images/02_changepwd.png)

*图 2　首次登录强制修改默认密码*

登录后进入工作台，左侧为「查询 / 建模 / 导入 / 插件 / 帮助」功能入口，右上角显示当前登录用户 `admin` 与当前图 `default`（图 3）。

![图3 登录后的查询工作台](docs/images/03_workbench.png)

*图 3　登录成功后的 TuGraph 工作台*

---

## 三、任务二：模型建立、数据导入与增删改查

### 3.1 模型设计

采用属性图模型，围绕「电影—制片人」业务建模，共 2 类顶点、1 类关系：

| 标签 | 类型 | 属性（主键加粗） | 说明 |
| --- | --- | --- | --- |
| `person` | 顶点 | **id**(INT32)、name(STRING)、born(INT32)、poster_image(STRING) | 人物（演员 / 导演 / 制片人） |
| `movie` | 顶点 | **id**(INT32)、title(STRING)、tagline(STRING)、summary(STRING)、poster_image(STRING)、duration(INT32)、rated(STRING) | 电影 |
| `produce` | 关系 | 无属性，方向 `person → movie` | 某人担任某部电影的制片人 |

在「建模」页面选择`person`标签，可以看到主键 `id` 以及 `name`、`born`、`poster_image` 四个属性（图 4）；右侧模型图显示 `person —produce→ movie` 的结构（图 5）。

![图4 person 标签的属性定义](docs/images/04_model_person.png)

*图 4　person 顶点标签及其属性定义*

![图5 模型结构图](docs/images/05_model_graph.png)

*图 5　模型结构：person —produce→ movie*

### 3.2 数据导入

三份 CSV 采用 TuGraph 导入格式（首行 `LABEL=...`，第二行给出字段与类型），通过导入配置 `scripts/import.json` 声明 schema 与文件映射：

```json
{
  "schema": [
    {"label": "person", "type": "VERTEX", "primary": "id", "properties": [...]},
    {"label": "movie",  "type": "VERTEX", "primary": "id", "properties": [...]},
    {"label": "produce","type": "EDGE",  "constraints": [["person", "movie"]]}
  ],
  "files": [
    {"path": ".../person.csv",  "label": "person",  "format": "CSV", "header": 2,
     "columns": ["id", "name", "born", "poster_image"]},
    {"path": ".../movie.csv",   "label": "movie",   "format": "CSV", "header": 2,
     "columns": ["id", "title", "tagline", "summary", "poster_image", "duration", "rated"]},
    {"path": ".../produce.csv", "label": "produce", "format": "CSV", "header": 0,
     "SRC_ID": "person", "DST_ID": "movie",
     "columns": ["SRC_ID", "DST_ID"]}
  ]
}
```

执行导入：

```bash
lgraph_server -c /usr/local/etc/lgraph.json -d stop
lgraph_import -c import.json -d /var/lib/lgraph/data -g default
lgraph_server -c /usr/local/etc/lgraph.json -d start
```

导入日志显示三个标签被创建，并完成 sst 生成与落盘，整个过程约 0.3 秒：

```text
[INFO] Add vertex label:person
[INFO] Add vertex label:movie
[INFO] Add edge label:produce
[INFO] Import finished in 0.307518 seconds.
```

导入结果核对（图 6）：`person` 顶点 665 个、`movie` 顶点 54 个，`produce` 关系 60 条。

![图6 导入结果统计](docs/images/06_import_result.png)

*图 6　导入后的数据规模*

导入后查询 `MATCH (n:person) RETURN n LIMIT 20`，可以直接看到图谱中的真实人物节点（图 7），说明数据已经可查。

![图7 顶点数据可视化](docs/images/07_graph_view.png)

*图 7　person 顶点数据的图谱可视化*

### 3.3 增删改查

**（1）创建（CREATE）**：新增一名人物节点，`id=99901`，姓名 `Zhou Xingchi`，出生年 1962：

```cypher
CREATE (p:person {id: 99901, name: 'Zhou Xingchi', born: 1962}) RETURN p
```

执行结果返回 1 个 `person` 节点（图 8）。

![图8 创建节点](docs/images/08_crud_create.png)

*图 8　CREATE 创建节点*

**（2）更新（SET）**：把该节点的 `born` 由 1962 改为 1963：

```cypher
MATCH (p:person {id: 99901}) SET p.born = 1963 RETURN p
```

![图9 更新属性](docs/images/09_crud_update.png)

*图 9　SET 更新节点属性*

**（3）删除（DELETE）**：删除该节点：

```cypher
MATCH (p:person {id: 99901}) DELETE p
```

返回 `<SUMMARY> deleted 1 vertices, deleted 0 edges.`（图 10），说明删除成功且没有级联删除边（该节点没有关系）。

![图10 删除节点](docs/images/10_crud_delete.png)

*图 10　DELETE 删除节点*

**（4）查询（MATCH）**：查询语句贯穿上述操作，前面图 7 的 `MATCH (n:person) RETURN n LIMIT 20` 即为典型查询。

> 补充说明：删除带关系的节点时需要同时删除边，例如
> `MATCH (p:person {id: 1})-[r]-() DELETE r, p`，否则 TuGraph 会因存在悬挂边而报错。

---

## 四、任务三：自拟聚合查询

### 4.1 需求设计

业务问题：**哪些制片人出品的电影最多？** 需要按制片人分组、统计其出品的电影数，并按数量倒序排列取前 10 名。Cypher 没有显式 `GROUP BY`，分组由聚合函数（`count`）隐式完成。

### 4.2 Cypher 语句

```cypher
MATCH (p:person)-[:produce]->(m:movie)
RETURN p.name AS producer, count(m) AS movie_count
ORDER BY movie_count DESC, producer
LIMIT 10
```

### 4.3 运行结果

![图11 聚合查询：制片人出品电影数 Top10](docs/images/11_agg_producer.png)

*图 11　聚合查询结果（table 视图）*

结果解读：

- Bob Weinstein 与 Harvey Weinstein 各出品 4 部，并列第一；
- Christopher Nolan、Joel Silver、Peter Jackson 各 3 部；
- Francis Ford Coppola、Gary Kurtz、George Lucas 各 2 部；
- 其余（Adam McKay、Alfonso Cuarón 等）各 1 部。

该结果符合「制片人—电影」一对多关系的数据分布：`produce` 关系共 60 条，涉及 665 个人物，说明数据集里绝大多数人物只参与 1 部电影。

### 4.4 扩展聚合：按电影分级统计数量与平均时长

```cypher
MATCH (m:movie)
RETURN m.rated AS rated, count(*) AS movie_count, avg(m.duration) AS avg_duration
ORDER BY movie_count DESC
```

![图12 聚合查询：分级维度的数量与平均时长](docs/images/12_agg_rating.png)

*图 12　按分级分组的计数与平均时长*

结果解读：

| 分级 | 电影数 | 平均时长（分钟） |
| --- | --- | --- |
| R | 29 | 129.97 |
| PG-13 | 14 | 139.43 |
| PG | 9 | 105.67 |
| G | 1 | 88 |
| NR | 1 | 96 |

数据集中 R 级影片占比最高（29/54），PG-13 级平均片长最长（约 139 分钟），符合「限制级影片数量多、青少年向大片时长偏长」的常见规律。

---

## 五、遇到的问题与解决方法

| # | 问题现象 | 原因 | 解决方法 |
| --- | --- | --- | --- |
| 1 | 启动报 `libvsag.so: cannot open shared object file` | deb 把库放在 `/usr/local/lib64/lgraph`，未加入 ld 搜索路径 | 写入 `/etc/ld.so.conf.d/tugraph.conf` 后 `ldconfig` |
| 2 | 启动报 `version 'GFORTRAN_7' not found` | `libvsag.so` 依赖 gfortran 7 运行时，22.04 只带 `libgfortran5`（GFORTRAN_8~12），软链无效 | 从 Ubuntu 18.04 源取 `libgfortran4` 解包后放入库目录 |
| 3 | Web 界面能打开但点「登录」无任何请求 | 新版前端（browser-resource）把 API 指向 `host:7001`，deb 包并未提供 7001 服务 | 将 `lgraph.json` 的 `web` 改为旧版 `resource` 目录后重启 |
| 4 | 重建数据目录后 `admin` 密码变回默认 | 用户与密码信息保存在数据目录中，`rm -rf` 数据目录即重置 | 重新登录并按提示改密 |
| 5 | 导入报 `vertex label [produce] not found in schema` | 边文件缺少端点声明，导入器把它当成顶点文件 | 在 files 条目中补 `"SRC_ID": "person"`、`"DST_ID": "movie"` |
| 6 | 首次登录一直停留在改密页 | TuGraph 强制首次登录修改默认密码 | 完成改密后重新登录 |

---

## 六、实验总结

1. **图数据库的优势在于「关系即一等公民」**：本次建模中「谁出品了哪部电影」直接落成 `produce` 边，聚合查询只需一条 `MATCH (p)-[:produce]->(m)` 即可完成多跳关联统计；若用关系型数据库，需要 `person` / `movie` / `produce` 三张表并写 JOIN，关系越深 SQL 越冗长。
2. **Cypher 的心智模型更贴近业务**：`() -[]-> ()` 的写法把「点—边—点」的路径直接表达出来，分组通过聚合函数隐式完成，不需要显式 `GROUP BY`。
3. **部署环节同样重要**：本次实验一半以上的时间花在环境上（动态库路径、gfortran 版本、前后端版本匹配），这让我理解了「数据库能跑起来」和「数据库好用」之间的差距，也学会了看日志定位问题（`ldd` 查依赖、`ss -ltn` 查端口、日志查 `Server started`）。
4. **数据导入要严格对齐 schema**：CSV 的表头、列顺序、类型、边端点声明必须与 schema 一致，否则导入器给出的报错（如 `vertex label [produce] not found`）需要结合配置逐项排查。

---

## 附录：仓库结构

```text
.
├── README.md                     # 本报告
├── data/
│   ├── person.csv                # 人物顶点数据（665 条）
│   ├── movie.csv                 # 电影顶点数据（54 条）
│   └── produce.csv               # 制片关系（60 条）
├── scripts/
│   ├── import.json               # 数据导入配置（schema + 文件映射）
│   ├── deploy.sh                 # 安装 / 启动脚本
│   └── queries.cypher            # 增删改查与聚合查询语句
└── docs/images/                  # 实验截图
```

## 参考资料

- TuGraph 官方文档：<https://tugraph-db.readthedocs.io/>
- TuGraph 开源仓库：<https://github.com/TuGraph-family/tugraph-db>
- Cypher 语法参考：<https://tugraph-db.readthedocs.io/zh-cn/latest/5.developer-manual/6.interface/1.cypher.html>
