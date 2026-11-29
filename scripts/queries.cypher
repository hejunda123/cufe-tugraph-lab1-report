// 专业综合实践 实验1：TuGraph Cypher 语句汇总
// 说明：在 Web UI 的「查询」页执行，或用 lgraph_cli 交互执行

// ============ 一、基础查询 ============

// 1. 查询全部节点（限 20 个）
MATCH (n:person) RETURN n LIMIT 20;

// 2. 按标签统计顶点数量（导入结果核对）
MATCH (n) RETURN labels(n) AS label, count(*) AS cnt;

// 3. 按标签 + 属性精确查询
MATCH (n:person {name: 'Keanu Reeves'}) RETURN n;

// 4. 查询任意关系
MATCH p = (n)-[r:produce]->(m) RETURN p LIMIT 20;

// ============ 二、增删改查 ============

// 5. 创建节点
CREATE (p:person {id: 99901, name: 'Zhou Xingchi', born: 1962}) RETURN p;

// 6. 更新节点属性
MATCH (p:person {id: 99901}) SET p.born = 1963 RETURN p;

// 7. 删除节点（无关系）
MATCH (p:person {id: 99901}) DELETE p;

// 8. 删除节点及其所有关系（有边时必须一起删）
// MATCH (p:person {id: 99901})-[r]-() DELETE r, p;

// 9. 创建关系：让某人成为某电影的制片人
// MATCH (p:person {name: 'Zhou Xingchi'}), (m:movie {id: 130})
// CREATE (p)-[r:produce]->(m) RETURN r;

// ============ 三、聚合查询 ============

// 10. 自拟聚合查询：每位制片人出品的电影数 Top10
MATCH (p:person)-[:produce]->(m:movie)
RETURN p.name AS producer, count(m) AS movie_count
ORDER BY movie_count DESC, producer
LIMIT 10;

// 11. 扩展聚合：按电影分级统计数量与平均时长
MATCH (m:movie)
RETURN m.rated AS rated, count(*) AS movie_count, avg(m.duration) AS avg_duration
ORDER BY movie_count DESC;

// 12. 多阶段聚合：先按制片人统计，再用 WITH 过滤
MATCH (p:person)-[:produce]->(m:movie)
WITH p, count(m) AS movie_count
WHERE movie_count >= 3
RETURN p.name AS producer, movie_count
ORDER BY movie_count DESC;
