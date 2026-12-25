---
cssclasses: [classnote]
tags: [CS424, 期末通关笔记]
---

# 06 · Cyclone 状态机规格说明与性质验证（Q4 整题 25 分）

> **本篇定位**：直接锁定 CS424 期末 **Q4 整道大题（25 分）**！从 2024 到 2026 年，连续 **6/6 场场场必考**（1 月正考 3 次地铁闸机、Autumn 补考 3 次铁路道口闸门），而且今年教学计划明确把第 7–9 周排成了 **“Cyclone – advanced”**，W8-1 和 W8-2 已经正式讲了路径算子、合格轨迹和三道现场建模题！
>
> **好消息**：Cyclone 是授课老师 Hao Wu 自己团队研发的工具，语法非常干净、像搭积木一样有规律。只要按本篇把每一块语法认全、避开几个固定扣分坑，这 **25 分是全卷最容易稳稳全拿的送分堡垒**！

> [!abstract] 读完这一篇，你会彻底掌握这 5 件事
> 1. **Cyclone 到底是什么**：为什么写完状态图后，Cyclone 靠底层 SMT 求解器（Z3）就能帮我们自动验证安全性质。
> 2. **Cyclone 完整精确语法**：外壳、变量、节点/状态修饰词、转移边（含 `+` / `*` / `[S]`）、不变式、断言和 `goal` 块逐行讲透。
> 3. **W8-1 路径条件 6 大算子与合格轨迹 4 关**：`n`、`_`、`->`、`^{i:j}`、`>>i`、`<<i` 的精确数法，以及 `check for / upto / each` 与 `enumerate for` 的区别。
> 4. **状态图翻 Cyclone 4 步通用模板 + 反例验证思维**：彻底搞懂什么时候用 `assert`、什么时候用 `invariant`，为什么“找不到反例 = 证明安全”。
> 5. **两大真题原型 + W8-2 三道进阶建模题全通关**：地铁闸机、铁路道口闸门、装包顺序、类型约束、除冰滑行道一次打通！

---

## 一、零基础入门：Cyclone 是什么？它帮我们干什么？

### 1.1 先看一个生活痛点：靠人脑测状态机一定会漏！

想象你在给一座地铁站设计自动闸机，或者给铁路道口设计栏杆控制器。系统运行起来会有各种状态（锁着、开着、亮红灯、抬栏杆），而且会不停地在状态之间来回跳转。

你想向老板担保一句安全承诺：
- 地铁闸机：**“乘客不投币，绝不可能推过闸机！”**
- 铁路道口：**“绝不可能出现‘亮红灯（火车要来）同时栏杆还开着’的致命惨剧！”**

怎么证明你的设计没漏洞？如果只靠自己随手试两三条操作序列，漏掉某条刁钻路径就可能出大事。

**Cyclone** 就是为了解决这个问题而生的**图 / 状态机形式化建模与有界验证（Bounded Verification）语言**（由 Wu 老师团队开发）：
1. 你把系统的**状态图**和**要查的性质**写成一份 Cyclone 规格说明（specification）；
2. Cyclone 底层把你的图和条件翻译成逻辑约束，丢给 **SMT 求解器（例如 Z3）**；
3. 你再告诉 Cyclone 一个步数上界 $k$（比如“查 1 到 5 步以内的所有走法”），它就会像超级侦探一样，把 $k$ 步以内成千上万条路径全部搜一遍：
   - 如果你在找**合法方案**（如装包顺序、除冰路线）→ 它帮你直接吐出一条（`check`）或全部（`enumerate`）满足要求的路径！
   - 如果你在查**安全性质**（如闸机、道口）→ 它专门帮你找**违反安全性的反例路径（Counter-example）**；如果在 $k$ 步以内一条反例都找不到（`No Path found.` / `No Counter-example found.`），就证明系统在这个步数范围内是安全的！

```mermaid
flowchart LR
    A["状态图 + 安全性质"] --> B["写成 Cyclone 规格"]
    B --> C["Cyclone 编译器"]
    C --> D["底层 SMT 求解器 (Z3)"]
    D --> E["输出解路径 / 反例路径 / 无解(安全)"]
```

> [!summary] 总结
> - **Cyclone** 是基于图与状态机的形式化规格与有界验证语言，底层调用 SMT 求解器（Z3）在给定步数 $k$ 内自动搜索路径。
> - **两大用法**：① **找方案**（求满足条件的路径）；② **验安全**（找违反安全的反例路径，无反例即安全）。

---

## 二、Cyclone 完整语法零基础逐行教程（100% 核对实跑语法！）

### 2.1 一份规格的固定排兵布阵（顺序绝不能乱！）

先看 Cyclone 规格的**两套完全等价的骨架词汇**（官方教程 1.1 & 1.2 节明文规定，两套意思完全一样，只是叫法分别贴合“图论问题”和“状态机问题”）：

| 含义 | 图视角写法（W8-2 建模题常用） | 状态机视角写法（Q4 真题常用） |
|---|---|---|
| 整份规格外壳 | `graph 名字 { ... }` | `machine 名字 { ... }` |
| 节点 / 状态 | `node 名字 { ... }` | `state 名字 { ... }` |
| 转移边 | `edge { A -> B }` | `trans 名字 { A -> B }` |

无论你用哪一套词，整份规格**从上到下的书写顺序是硬规定**，写乱了编译器直接报错：

```text
option-trace=true;                // ① 可选配置项：必须写在最外面、最顶部！

machine MySystem {                // ② 规格外壳（也可以写 graph MySystem）
    // ③ 变量声明区：bool / int / enum（绝对不能写在 state 后面！）
    bool flag;
    enum {RED, GREEN} light;

    // ④ 节点 / 状态定义区
    start normal state S0 { ... }
    normal state S1 { ... }

    // ⑤ 转移边定义区
    trans t1 { S0 -> S1 on "go" }

    // ⑥ 不变式区（可选）：必须写在 trans 之后、goal 之前！不能写进 goal！
    invariant Safe { ... ; }

    // ⑦ 目标检查区（必须有）
    goal {
        ...
        check for ... reach (...)
    }
}
```

> [!warning] 两个实跑验证过的语法硬雷！
> 1. **变量声明必须放最前面**：把 `bool` / `enum` 写到 `state` 或 `node` 后面会直接报语法错误！
> 2. **`invariant` 必须放 `goal` 外面**：把 `invariant` 写进 `goal { ... }` 里面也会直接报语法错误！

> [!summary] 总结
> - `graph/node/edge` 与 `machine/state/trans` 是完全等价的两套关键字。
> - 顺序铁律：**`option`（最顶）→ 变量 → 节点/状态 → 转移边 → `invariant`（在 `goal` 外）→ `goal`**。

---

### 2.2 节点与状态的 4 个修饰词（Modifiers）

声明每个节点/状态时，前面要挂修饰词，一共有 4 个，记住它们的三条硬规矩（W8-1 课件 p.11 原文）：

| 修饰词 | 含义 | 关键规矩与避坑点 |
|---|---|---|
| `abstract` | **纯节点**，花括号里**不放代码**（如 `abstract node T1{}`） | 只关心图结构和路径形状时用它 |
| `normal` | **普通节点/状态**，花括号里**允许放赋值代码** | **⚠️ 坑王**：只要花括号里写了赋值语句（如 `light = #RED;`），就**必须写 `normal`**！漏写 `normal`，花括号里的赋值会被 Cyclone 整个忽略！ |
| `start` | **起始节点**（图的唯一入口） | **一份规格只能恰好有一个 `start`！** 写两个 `start` 直接报错！ |
| `final` | **终止节点**（路径允许停在这里） | 一份规格可以有**多个** `final`；如果 `goal` 里没写 `reach (...)`，Cyclone 只认 `final` 节点（既没 `reach` 又没 `final` 直接报语义错误！） |

**规矩补充**：
- **`abstract` 和 `normal` 不能同时用**在同一个节点上！合法组合：`abstract start node S{}`、`abstract final node T1{}`、`start normal state Locked { ... }`、`final normal node B{}`。
- **命名避坑**：连字符 `-` 在 Cyclone 里会被当成减号！题目状态图如果写着 `Un-Locked`，写进代码时**必须改成 `Unlocked`**（不能写 `Un-Locked`）！
- **多入口怎么破？**（W8-2 重点套路！）：既然 `start` 只能有一个，当题目说“从哪个包先装都行”或“从 LowerGate 或 RaiseGate 开始都行”时，怎么办？
  → **造一个假起节点（dummy start node）`S`**，设为唯一 `start`，再从 `S` 连边指向所有真正的入口节点！（注意路径长度会因此多出 `S` 走出去的那 1 步！）

> [!summary] 总结
> - `abstract`（无代码）与 `normal`（有代码）二选一；**写了赋值必加 `normal`**！
> - **`start` 只能有 1 个**（多入口用假起节点 `S`）；`final` 可有多个（不写 `reach` 时必须标 `final`）。
> - 名字里**不能带连字符 `-`**（`Un-Locked` 改成 `Unlocked`）。

---

### 2.3 变量声明、枚举 `#` 与转移边（含 `+` / `*` / `[S]` 简写）

#### (1) 变量类型与运算符

| 类型 | 声明写法 | 赋值写法 | 比较 / 布尔运算 |
|---|---|---|---|
| 布尔型 `bool` | `bool coin;` | `coin = true;` / `coin = false;` | `!coin`（非）、`&&`（与）、<code>&#124;&#124;</code>（或） |
| 整数型 `int` | `int x;` | `x = x + 1;` | `==`, `!=`, `<`, `<=`, `>`, `>=` |
| 枚举型 `enum` | `enum {RED, GREEN} light;` | **`light = #RED;`** | **`light == #RED`** |

> [!warning] 三个高频手滑坑！
> 1. **枚举值前面必须加井号 `#`！** 写 `light = #RED;` 和 `gate == #OPEN`，绝不能漏掉 `#`！
> 2. **赋值用单个 `=`，断言/不变式里比较必须用双等号 `==`！** W8-2 课上老师专门停下来强调：`assert` 里必须是布尔表达式，写 `type_x = type_y` 是赋值不是判断，直接错！
> 3. **想看每一步各变量取了什么值**（比如 W8-2 类型推断题），必须在整份规格最顶部写 **`option-trace=true;`**（带分号！）。

#### (2) 转移边（`edge` / `trans`）的 4 种写法

1. **普通单向有向边**：
   ```text
   edge { A -> B }
   ```
2. **带名字和事件标签的状态机转移**（Q4 闸机真题用！）：
   ```text
   trans t1 { Locked -> Unlocked on "coin" }
   trans t3 { Locked -> Locked on "push" }     // 自环千万别漏！
   ```
3. **群连运算符** `+` 和 `*`（W8-2 现场编程必会！）：
   - `edge { A -> + }`：从 `A` 连向**除 `A` 自己以外的所有节点**（不含自环）。
   - `edge { A -> * }`：从 `A` 连向**包括 `A` 自己在内的所有节点**（含自环）。
4. **排除列表 `[...]`**（配合假起节点 `S` 必用！）：
   - `edge { T1 -> + [S] }`：从 `T1` 连向**除 `T1` 自己和 `S` 以外的所有节点**！（防止路径走回假起节点 `S`！）
   - 也可以排多个：`A -> + [B, C, D]`。

> [!summary] 总结
> - 枚举引用必带 **`#`**（`#RED`、`#INT`）；赋值写 `=`，断言比较写 `==`；想打印变量轨迹在顶部加 `option-trace=true;`。
> - 转移边简写：`-> +` 连除自己外全部，`-> *` 连含自己全部，`-> + [S]` 额外排掉 `S`。状态机带事件名写 `trans t1 { A -> B on "event" }`。

---

### 2.4 W8-1 核心：路径条件（Path Conditions）的 6 种算子

如果想约束“路径本身的形状”（例如：经过某节点几次、哪步紧跟哪步、第 3 步是什么），就要用到 Cyclone 的 **6 种路径算子（Path Operators）**，写在 `goal` 的 `condition (...)` 里！

| 算子 | 含义 | 示例 | 白话解读 |
|---|---|---|---|
| `n` | 具名节点 `n` | `A` | 路径至少经过节点 `A` 一次 |
| `_` | **单个**任意节点通配符 | `A -> _ -> A` | 从 `A` 出发经任意 **1 个**中间节点回到 `A`（长 2 的环） |
| `->` | 紧邻的一步转移 | `A -> B` | 路径里至少连续走过一次 `A -> B`（中间不能夹别的节点！） |
| `^{i:j}` / `^{i}` | 出现次数（闭区间 `i` 到 `j`；单数表示恰好 `i` 次） | `(A -> B)^{2}` 或 `T1^{1}` | 节点或路径出现 `i` 到 `j` 次；只写 `^{i}` 表示**恰好 `i` 次** |
| `>>i` | 从**左**往右第 `i` 个位置（**从 0 数！** 省略 `i` 默认 `0`） | `>>2(A -> B)` | 转移 `A -> B` 必须出现在**第 3 个位置**（下标 `0, 1, 2`） |
| `<<i` | 从**右**往左第 `i` 个位置（**从 0 数！** 省略 `i` 默认 `0`） | `<<(A -> B)` | 转移 `A -> B` 必须是路径的**最后一条转移**（从右第 `0` 个） |

**逻辑组合与 `let` 命名**：
- 可以用 `&&`（并且）、<code>&#124;&#124;</code>（或者）、`!`（非，禁止经过/不满足）、`^`（单独的 `^` 是异或，带 `{}` 的 `^{i}` 才是次数！）组合复合路径条件；`condition (c1, c2)` 里逗号也等价于 `&&`。
- 用 **`let cond1 = T4->T3;`** 把复杂条件存成名字，后面在 `condition (cond1 && cond2)` 里直接引用！

#### 实战秒懂：在一条示例路径上把 6 个算子全过一遍！

设路径为 $\pi = (q_0, q_1, q_2, q_3, q_4) =$ `S0 → S1 → S2 → S1 → S3`。
- 注意：**这条路径有 $5$ 个节点、$n = 4$ 条转移！** 路径长度 $n$ 永远数的是**转移条数（箭头数）**，不是节点数！
- 4 条转移的位置编号如下：

| 转移 | 起点→终点 | 从左往右下标 (`>>`) | 从右往左下标 (`<<`) |
|---|---|---|---|
| `S0 -> S1` | $q_0 \to q_1$ | `>>0`（第 1 条） | `<<3` |
| `S1 -> S2` | $q_1 \to q_2$ | `>>1`（第 2 条） | `<<2` |
| `S2 -> S1` | $q_2 \to q_3$ | **`>>2`（第 3 条）** | `<<1` |
| `S1 -> S3` | $q_3 \to q_4$ | `>>3`（第 4 条） | **`<<0` 或 `<<`（最后一条）** |

逐条检验下面 6 个条件在这条路径上成不成立：
1. `S1^{2}`：**成立**（`S1` 在 $q_1, q_3$ 恰好出现 2 次）。
2. `S1 -> S1`：**不成立**（`->` 要求**连续一段**；两个 `S1` 中间隔着 `S2`，不连续！）。
3. `S1 -> _ -> S1`：**成立**（$q_1 =$ `S1`，中间 $q_2 =$ `S2` 匹配通配符 `_`，$q_3 =$ `S1`）。
4. `>>2(S2 -> S1)`：**成立**（位置 `2` 即第 3 条转移正好是 `S2 -> S1`）。
5. `<<(S1 -> S3)`：**成立**（省略下标即 `<<0`，最后一条转移正好是 `S1 -> S3`）。
6. `(S1 -> S2)^{2}`：**不成立**（只出现 1 次，不是 2 次）。

> [!warning] 路径条件的 3 个经典扣分陷阱！
> 1. **`>>2` 是第 3 个位置，不是第 2 个！** 下标从 `0` 开始数：`0` 第 1 位、`1` 第 2 位、`2` 第 3 位！
> 2. **给一段路径加次数，必须加括号！** 写 **`(D->B)^{1}`**，绝不能写成 `D->B^{1}`（官方编译器直接报 `Syntax error: illegal use of occurrence operator.`）；单个节点可省括号如 `T1^{1}`。
> 3. **一个 `_` 只顶 1 个节点，不是任意多个！** 想写“`T5` 排在 `T2` 前面（中间隔几个都行）”，6 个包里最多隔 4 个，必须把 0 到 4 个 `_` 的五种情况用 `||` 全拼起来：
>    `T5->T2 || T5->_->T2 || T5->_->_->T2 || T5->_->_->_->T2 || T5->_->_->_->_->T2`！

> [!summary] 总结
> - **6 个路径算子**：`n`（经过）、`_`（单节点通配）、`->`（连续一步）、`^{i:j}` / `^{i}`（次数，路径必加括号）、`>>i`（左起 0 计数）、`<<i`（右起 0 计数，默认最后一条）。
> - **长度 $n$ 永远数转移条数**，$n$ 条转移对应 $n + 1$ 个节点。

---

### 2.5 W8-1 理论核心：合格轨迹（Eligible Traces）4 关 & `goal` 的 5 种检查方式

Cyclone 在图里搜出来的路径，怎样才算一个**合格轨迹（Eligible Trace）**？

W8-1 把一条轨迹记为 $\tau = \langle q_0, \sigma_0 \rangle \cdots \langle q_n, \sigma_n \rangle$（其中 $q_i$ 是第 $i$ 个节点，$\sigma_i$ 是走完 $q_i$ 后的变量存储值），把查询需求记为三元组 $Q = (\Phi, \mathcal{A}, R_{\text{eff}})$：
- $\Phi$：路径条件 → 对应 `goal` 里的 **`condition (...)`**
- $\mathcal{A}$：目标断言 → 对应 `goal` 里的 **`assert (...);`**（默认检查路径最后一个节点上的变量取值！）
- $R_{\text{eff}}$：允许停靠的终点集合 → 对应 `goal` 里的 **`reach (...)`**（若不写 `reach`，则自动取所有标了 `final` 的节点！）

一条轨迹 $\tau$ 必须**同时过 4 关（全是 `and`，一关不过即出局）**才算合格：

| 版本 | ① 合法轨迹与长度 | ② 满足路径条件 | ③ 满足所有断言 | ④ 终点合法 | 对应 `goal` 写法 |
|---|---|---|---|---|---|
| **恰好 $k$ 步** (`Eligible^k`) | $\tau \in \text{Traces}_k(G)$（每步图里有边，且长度正好 $k$） | $\tau \models_{\text{path}} \Phi$ | $\forall a \in \mathcal{A} : \tau \models_{\text{goal}} a$ | **$q_k \in R_{\text{eff}}$** | `check for k` / `enumerate for k` |
| **长度 $1$ 到 $k$** (`Eligible^{1:k}`) | $\tau \in \text{Traces}_{1:k}(G)$（长度 $1 \le n \le k$） | $\tau \models_{\text{path}} \Phi$ | $\forall a \in \mathcal{A} : \tau \models_{\text{goal}} a$ | **$q_n \in R_{\text{eff}}$**（按自身长度 $n$ 查！） | `check upto k` / `check for 1,2,...,k` |

> [!tip] 为什么要区分 `q_k` 和 `q_n`？
> 在 `check upto 4`（长度 1 到 4）里，一条长度只有 $n = 3$ 的轨迹压根没有 $q_4$，所以第 4 关必须按这条候选轨迹**自己的长度 $n$** 查终点 $q_n \in R_{\text{eff}}$！同时 $\text{Eligible}^{1:k}_{G,Q} = \bigcup_{n=1}^{k} \text{Eligible}^{n}_{G,Q}$（各长度合格轨迹求并集，注意 $n$ 从 1 起，0 步不算）。

**`goal` 块的 5 种检查指令速查表**：

| 指令写法 | 查什么长度？ | 返回什么？ | 注意事项 |
|---|---|---|---|
| `check for 5` | 只查长度**恰好**为 5 | 找到就返回 **1 条**解 | 最常用的固定长度查找 |
| `check for 1,2,3,4` | 1、2、3、4 **合起来查一次** | 任一长度找到即返回 **1 条**解 | 等价于 `check upto 4` 的搜索范围 |
| `check each 3,5,7` | 3、5、7 **分开各自查** | 每个长度各报各的结果 | 区分 `for`（合查）与 `each`（分查） |
| `check upto 10` | 长度 **1 到 10**（含） | 找到就返回 **1 条**解 | 对应 `Eligible^{1:10}` |
| `enumerate for 6` | 长度**恰好**为 6 | 列出**全部**解路径！ | **一份规格最多一条 `enumerate`，且只能接单个长度！** |

**标准 `goal` 语句排列顺序**：
```text
goal {
    let cond1 = ...;                      // 可选：先存路径条件
    assert (...);                         // 可选：断言单独一行，末尾加分号！
    check upto 5 condition (cond1) reach (S1, S2)   // check/enumerate 放最后一行，condition 在 reach 前！
}
```

> [!summary] 总结
> - **合格轨迹 4 关**：① 是图上合法轨迹且长度达标；② 满足 $\Phi$（`condition`）；③ 满足 $\mathcal{A}$（`assert`）；④ 终点 $q_k$（或 $q_n$）在 $R_{\text{eff}}$（`reach`/`final`）里。
> - **`check` 只返回 1 条解，`enumerate` 列出全部解**（但 `enumerate` 一份规格限写 1 条且只接单一长度）。

---

## 三、把状态图翻成 Cyclone 的 4 步通用模板 + 反例验证思维

### 3.1 4 步通用翻译模板（考场写 Q4 直接照着走！）

拿到 Q4 状态机大题，哪怕是没见过的全新状态图，按下面 4 步走绝对稳拿 25 分：

1. **第 1 步 · 定变量（Variables）**：
   - 盯住题目要验证的那句**性质（Property）**，看里面提到了哪几个物理概念（如“闸门开/关”+“红/绿灯”，或者“投币”+“能否通过”）。
   - 给每个概念建一个语义清晰的变量（用 `bool` 或 `enum { ... }`），**并在代码注释和文字说明里写清每个变量的含义**（题面每次都强调 *"You should clearly define every variable used in your Cyclone specification."*，这是明确得分点！）。
2. **第 2 步 · 写状态（States）与赋值**：
   - 数清状态图上有几个圆圈，每个圆圈写一个 `normal state Name { ... }`（记住去掉连字符 `-`！）。
   - 找出唯一初始状态加 `start`；若题面说“两个状态都可以当起点”，可以挑一个做 `start` 并写一句英文解释，或者建一个假起节点 `Init` 指向两者。
   - **关键细节**：在**每一个** `normal state` 里，把所有变量的值都明确赋一遍！（如果某个状态漏给某变量赋值，该变量会保留上一个状态的旧值，可能造出假反例！）
3. **第 3 步 · 抄转移（Transitions）**：
   - 数清图上每一条箭头，特别是**自己指向自己的自环（self-loop）**，千万别漏！
   - 没事件标签写 `trans t1 { A -> B }`，有事件标签写 `trans t1 { A -> B on "coin" }`。
4. **第 4 步 · 写性质与 `goal`（反例验证思维！）**：
   - 问自己：题目给的是**“一个坏情形（问它会不会出现）”**还是**“一条永远成立的安全铁律”**？
   - 然后决定用 `assert` 还是 `invariant`，最后写 `check for 1,2,3,4,5 reach (所有状态)`！

> [!important] 为什么验证安全性要找“反例路径”？——`assert` vs `invariant` 一眼分清！
> 形式化验证里有一个黄金原则：**要证明“坏事不会发生”，最直接的办法就是让求解器拼命去寻找一条“坏事发生的路径（反例）”！** 如果穷尽所有可能路径都找不到反例，那就证明系统是安全的！
>
> | 题面问法特征 | Cyclone 怎么写 | 写在哪里 | 求解器在干嘛 | 安全的输出 |
> |---|---|---|---|---|
> | **给定一个危险情形**，问会不会出现<br>例：`Gate is open and light is red` | **`assert (gate == #OPEN && light == #RED);`** | 写在 **`goal` 里面** | 拼命找一条最后停在“闸门开且红灯”的路径 | **`No Path found.`**（找不到坏路径 → 安全！） |
> | **给定一条永远成立的安全规则**<br>例：`A customer can never pass through without inserting a coin` | **`invariant NoFreePass { !(pass && !coin); }`** | 写在 **`trans` 后、`goal` 外面！** | 自动反转不变式，拼命找一条**破坏它**的反例路径 | **`No Counter-example found.`**（找不到反例 → 安全！） |

> [!summary] 总结
> - **4 步套路**：① 从性质提炼变量并写清注释 → ② 圆圈变 `normal state`（每状态给齐变量赋值、仅 1 个 `start`）→ ③ 箭头变 `trans`（别漏自环！）→ ④ 坏情形写 `goal` 内的 `assert`，永恒铁律写 `goal` 外的 `invariant`，最后配 `check for ... reach (...)`。
> - **反例思维**：安全验证 = 搜索坏路径；无解（`No Path found.` / `No Counter-example found.`）即证明在步数界内安全。

---

## 四、两大真题原型深度剖析 + W8-2 三道进阶建模套路

### 4.1 真题原型 A：地铁闸机 Turnstile（1 月正考 3/3 场原题！）

先看原题状态图（2024-01、2025-01、2026-01 三年 1 月正考一字不差）：

![[2026-CS424-January-Q4a.png|520]]

- **状态**：`Locked`（起始状态）、`Un-Locked`（代码里必须改成 **`Unlocked`**！）。
- **转移**：共 4 条——`Locked -> Unlocked` (`coin`)、`Unlocked -> Locked` (`push`)、以及**两条容易漏的自环**：`Locked -> Locked` (`push`)、`Unlocked -> Unlocked` (`coin`)！
- **变量设计**：性质是 *"A customer can never pass through without inserting a coin."*（不投币永远推不过去），提炼 2 个布尔变量：
  - `bool coin;`：自上次锁上后是否投过币（`true` = 已投币）
  - `bool pass;`：当前转杆是否解锁允许乘客推过（`true` = 可通过）
- **状态赋值**：
  - `Locked`（开局或推过后）：`coin = false; pass = false;`
  - `Unlocked`（仅能由 `coin` 转移进入）：`coin = true; pass = true;`
- **性质写法**：
  - “没投币却能通过”是 `pass && !coin`；
  - “永远不出现这种坏事”就是加一层外层取反，写进不变式：
    ```text
    invariant NoFreePass { !(pass && !coin); }
    ```
  - 等价写法（逻辑蕴含）：`pass` 成立则必已投币（`!pass || coin`），但 `!(pass && !coin)` 最直白好懂！
- **检查验证**：在 `goal` 里写 `check for 1,2,3,4,5 reach (Locked, Unlocked)`。1 到 5 步共 $2 + 4 + 8 + 16 + 32 = 62$ 条路径，Cyclone 实跑输出 `No Counter-example found.`，证明 5 步内绝不会逃票！

> [!summary] 总结
> - 地铁闸机核心注意点：**`Un-Locked` 改名 `Unlocked`**、**4 条转移别漏两条自环**、**`invariant` 写在 `goal` 外**、**两层否定 `!(pass && !coin)`**。

---

### 4.2 真题原型 B：铁路道口闸门 Gate Controller（Autumn 补考 3/3 场原题！）

看原题状态图（2024-Autumn、2025-Autumn、2026-Autumn 三年补考一字不差）：

![[2026-CS424-Autumn-Q4a.png|520]]

- **状态**：`LowerGate`（火车快到：亮红灯、放栏杆）、`RaiseGate`（火车离开：亮绿灯、抬栏杆）。
- **起点处理**：图注说两个状态都可以作初始状态；因为 Cyclone 规定只能有 1 个 `start`，可以任选一个如 `LowerGate` 做 `start`（并写一句英文说明：因为两个状态只是来回交替，从哪个出发结论完全一样！或者加假起节点 `Init` 连向两者）。
- **转移**：2 条双向边 `LowerGate -> RaiseGate` 与 `RaiseGate -> LowerGate`。
- **变量设计**：用两个枚举变量（清晰直观！）：
  - `enum {RED, GREEN} light;`
  - `enum {OPEN, CLOSED} gate;`
- **性质写法**：题目直接给出一个危险情形 *"Gate is open and light is red"*，放进 `goal` 的 `assert`（记得加 `#` 和双等号 `==`！）：
  ```text
  assert (gate == #OPEN && light == #RED);
  ```
- **检查验证**：`check for 1,2,3,4 reach (LowerGate, RaiseGate)`。因为每个状态都同时更新了 `light` 和 `gate`，Cyclone 实跑输出 `No Path found.`，证明这个危险情形不可能出现！（若像 2024-Autumn 那样问 *"check whether the following property is possible"*，末尾多写一句 *"No such path exists, so the property is not possible."* 即可满分！）

> [!summary] 总结
> - 道口闸门核心注意点：**枚举值带 `#`**（`#OPEN`, `#RED`）、**两个状态都写 `normal` 且同时给 `light` 和 `gate` 赋值**、**只写一个 `start`**、**`goal` 里必须有 `reach (LowerGate, RaiseGate)`**。

---

### 4.3 W8-2 进阶建模三套路（防止今年“Cyclone – advanced”考新题！）

今年 W8-2 现场编程连做三道进阶建模题，如果期末考出“不靠变量、靠路径条件”或“枚举约束求解”的新题，直接套下面三个现成套路：

#### 套路 1：排序 / 调度问题（如 6 个软件包的装包顺序 Package Installation）
- **建模思想**：**一个任务 = 一个 `abstract final node`，一种顺序 = 一条路径！不用开任何计数变量！**
- **多入口技巧**：加假起节点 `abstract start node S{}`，`edge { S -> + }`；各任务互相连但**排掉 `S`**：`edge { T1 -> + [S] }`（7 个节点、$6 + 6 \times 5 = 36$ 条边）。
- **规则翻译三板斧**：
  - “`T3` 紧跟 `T4`” → `let cond1 = T4->T3;`
  - “`T5` 在 `T2` 之前（中间隔几个都行）” → 6 个包最多隔 4 个，用 `_` 穷举并起来：
    `let cond2 = T5->T2 || T5->_->T2 || T5->_->_->T2 || T5->_->_->_->T2 || T5->_->_->_->_->T2;`
  - “每个包恰好装一次” → `let cond3 = T1^{1} && T2^{1} && T3^{1} && T4^{1} && T5^{1} && T6^{1};`
- **求解**：从 `S` 走 6 步，找 1 种用 `check for 6 condition (cond1 && cond2 && cond3)`，列全部用 `enumerate for 6 condition (...)`（实跑出 **60** 种：把 `T4T3` 绑一起共 5 块有 $5! = 120$ 种，`T5` 在 `T2` 前占一半即 $120 \div 2 = 60$！）。

#### 套路 2：约束求解 / 类型推断（Typing Constraint）
- **问题**：给 `function f(x) { const y = x; return y + 1; }` 推断 `x, y` 和返回值类型。
- **建模思想**：图只是最小舞台（仅 2 个 `normal` 节点 `A -> B`、长度 1），主角是顶部 `option-trace=true;` + `enum` 变量 + `goal` 里的 `assert`！
- **完整代码极简模板**（W8-2 实跑代码）：
  ```text
  option-trace=true;

  graph g {
      enum {INT, BOOL, STRING} type_x, type_y, type_r, type_1;

      start normal node A{}
      final normal node B{}
      edge { A -> B }

      goal {
          assert type_1 == #INT;
          assert type_x == type_y && type_r == type_y && type_y == type_1;
          check for 1
      }
  }
  ```
  四个变量各有 3 种取值（共 $3^4 = 81$ 种组合），求解器瞬间筛出唯一解：全为 `INT`！若再加 `assert type_r == #STRING;` 则冲突无解。

#### 套路 3：遍历每条边恰好一次（机场除冰滑行道 De-icing Taxiways / 欧拉路径）
- **原题图**：

![[CS424-W8-2-fig1-除冰滑行道图-p2.jpg|580]]

- **建模思想**：航站楼 = `abstract final node`，单向滑行道 = 单向 `edge`（绝对不能写反箭头！）；加假起节点 `S` 连向所有航站楼。
- **关键区别**：装包题要“每个**节点**一次”（`T1^{1}`），除冰题要“每条**转移**一次”——**转移必须加括号**：`(D->B)^{1}`！
- **长度怎么算**：9 条滑行道 = 9 步，加假起节点 `S` 的第一步 = **`enumerate for 10`**（如果先通过出度减入度推出只能从 `D` 出发、`A` 结束，把 `D` 设成 `start` 不加 `S`，则是 `enumerate for 9`；实跑结果共 **5** 条路线）。

> [!summary] 总结
> - **套路 1（排序调度）**：任务变 `abstract final node`，假起点 `S` + `+ [S]`，紧跟用 `->`、先后用 `_` 与 `||`、不重用 `^{1}`。
> - **套路 2（约束求解）**：`option-trace=true;` + `enum` + 最小一步图 `A->B` + `assert`（写 `==` 与 `#`）。
> - **套路 3（边遍历/欧拉路径）**：每条单向边写 `(A->B)^{1}`（必加括号！），长度数转移条数（含假起点加 1）。

---

## 五、考前速查卡与自测检验

### 5.1 高危避坑清单（写完 Q4 逐条核对！）

| 序号 | 核对项 | 怎么查才不丢分？ |
|---|---|---|
| 1 | **声明顺序** | `option` → 变量 → 节点/状态 → 转移 → `invariant` → `goal` |
| 2 | **`normal` 修饰词** | 凡是花括号里有赋值语句的状态，前面有没有写 **`normal`**？ |
| 3 | **唯一 `start`** | 全篇是不是**恰好只有一个 `start`**？ |
| 4 | **`reach` 或 `final`** | `goal` 里没写 `reach (...)` 时，节点上有没有标 `final`？ |
| 5 | **变量全定义 + 全赋值** | 题面要求解释每个变量含义写了吗？每个状态里是否给每个变量都赋了值？ |
| 6 | **符号细节** | 枚举值加 `#` 了吗？`assert`/`invariant` 里用的是 `==` 不是 `=` 吗？状态名里去掉 `-` 了吗？自环转移全写了吗？ |
| 7 | **路径算子细节** | `(A->B)^{1}` 加括号了吗？`>>i`/`<<i` 从 0 开始数对了吗？`n` 数的是转移数而不是节点数吗？ |

### 5.2 折叠自测题（先自己想，再点开！）

> [!question]- 自测 1：路径算子判断
> 已知路径 $\pi =$ `A → B → C → B → D`（注意数清长度 $n$），判断下面 5 个路径条件是否成立：
> 1. `B^{2}`
> 2. `B -> B`
> 3. `B -> _ -> B`
> 4. `>>1(B -> C)`
> 5. `<<(B -> D)`
>
> **参考答案**：
> 这条路径有 5 个节点、$n = 4$ 条转移：位置 0 是 `A->B`，位置 1 是 `B->C`，位置 2 是 `C->B`，位置 3（即 `<<0`）是 `B->D`。
> 1. `B^{2}`：**成立**（`B` 在 $q_1, q_3$ 恰好出现 2 次）。
> 2. `B -> B`：**不成立**（两次 `B` 不连续，中间夹了 `C`）。
> 3. `B -> _ -> B`：**成立**（$q_1 =$ `B`，中间 1 个节点 $q_2 =$ `C` 匹配 `_`，$q_3 =$ `B`）。
> 4. `>>1(B -> C)`：**成立**（下标从 0 起，位置 1 即第 2 条转移正好是 `B->C`）。
> 5. `<<(B -> D)`：**成立**（省略下标即 `<<0`，最后一条转移正好是 `B->D`）。

> [!question]- 自测 2：给 4 个包写 Cyclone 路径条件
> 有 4 个包 `T1, T2, T3, T4`，加假起节点 `S`。要求：① `T2` 必须在 `T4` 之前装（不一定紧挨着）；② 每个包恰好装一次。
> 请写出 `T1` 的边、`goal` 里的条件和 `enumerate` 语句，并算出共有几种装法？
>
> **参考答案**：
> - `T1` 的边：`edge { T1 -> + [S] }`（连向除自己和 `S` 外的所有包）。
> - `goal`：
>   ```text
>   goal {
>       let before = T2->T4 || T2->_->T4 || T2->_->_->T4;   // 4 个包中间最多隔 2 个！
>       let once = T1^{1} && T2^{1} && T3^{1} && T4^{1};
>       enumerate for 4 condition (before && once)
>   }
>   ```
> - 共有 $4! \div 2 = 24 \div 2 = 12$ 种装法！

> [!question]- 自测 3：找出一段 Cyclone 状态机代码里的 5 处致命错误
> ```text
> machine BadTurnstile {
>     start state Locked { coin = false; pass = false; }
>     state Un-Locked { coin = true; pass = true; }
>     bool coin;
>     bool pass;
>     trans t1 { Locked -> Un-Locked on "coin" }
>     goal {
>         invariant Safe { !(pass && !coin); }
>         check for 1,2,3
>     }
> }
> ```
>
> **参考答案**：至少有 5 处致命 Bug！
> 1. **变量声明位置错**：`bool coin; bool pass;` 必须放在所有 `state` 之前！
> 2. **漏了 `normal`**：两个状态花括号里都有赋值语句，必须写成 `start normal state` 和 `normal state`，否则赋值会被忽略！
> 3. **非法状态名**：`Un-Locked` 含减号 `-`，必须改成 `Unlocked`！
> 4. **`invariant` 位置错**：必须写在 `trans` 之后、`goal` 之外！
> 5. **缺少 `reach` 或 `final`**：两个状态都没标 `final`，`check for 1,2,3` 后面也没写 `reach (Locked, Unlocked)`，编译器直接报语义错误！（此外还漏了另外 3 条转移边！）

---

## 六、期末真题实战验收（含可照抄 25 分英文答卷！）

原题全套汇编见：[[classnote/CS424/往年题/按主题/07-Cyclone状态机规格|往年题 · 07 Cyclone 状态机规格]]。

> [!example]- 真题验收 1（1 月正考 3/3 场原题：2026-01 Q4(a) / 2025-01 Q4(a) / 2024-01 Q1 · 25 分）
> **原题摘要**：
> 地铁闸机状态图（见 §4.1 原图）：`Locked`（初始状态）与 `Un-Locked`，事件 `coin` 和 `push`。写出完整 Cyclone 规格说明，定义清楚每个变量，并描述性质：*"A customer can never pass through without inserting a coin."*
>
> **可直接照抄的 25 分英文答卷（已在 Cyclone 1.10 编辑器实跑通过！）**：
> ```text
> machine Turnstile {
>     bool coin;   // true: a coin has been inserted since the arms were last locked
>     bool pass;   // true: the arms are unlocked, so a customer can push through
>
>     start normal state Locked {
>         coin = false;
>         pass = false;
>     }
>     normal state Unlocked {
>         coin = true;
>         pass = true;
>     }
>
>     trans t1 { Locked -> Unlocked on "coin" }
>     trans t2 { Unlocked -> Locked on "push" }
>     trans t3 { Locked -> Locked on "push" }
>     trans t4 { Unlocked -> Unlocked on "coin" }
>
>     invariant NoFreePass { !(pass && !coin); }
>
>     goal {
>         check for 1,2,3,4,5 reach (Locked, Unlocked)
>     }
> }
>
> Variables:
> - coin (bool): true if a coin has been inserted since the arms were last locked; false otherwise.
> - pass (bool): true if the arms are unlocked and a customer can pass through; false when locked.
>
> States & Transitions:
> - Locked is the unique start state (coin = false, pass = false).
> - Unlocked is renamed from Un-Locked (since '-' is not allowed in identifiers) and is entered
>   only via coin transitions (coin = true, pass = true).
> - All four transitions (including self-loops t3 and t4) are specified.
>
> Property:
> - "A customer can never pass through without inserting a coin" is specified by the invariant
>   NoFreePass { !(pass && !coin); }, meaning the bad state (pass is true while coin is false)
>   can never hold. Cyclone searches for a counter-example path up to length 5; finding no
>   counter-example verifies the property within this bound.
> ```

> [!example]- 真题验收 2（Autumn 补考 3/3 场原题：2026-Autumn Q4(a) / 2025-Autumn Q4(a) / 2024-Autumn Q1 · 25 分）
> **原题摘要**：
> 铁路道口闸门控制器状态图（见 §4.2 原图）：`LowerGate` ⇄ `RaiseGate`，初始状态可为任一个。写出完整 Cyclone 规格说明，定义清楚每个变量，并描述/检查性质：*"Gate is open and light is red"*。
>
> **可直接照抄的 25 分英文答卷（已在 Cyclone 1.10 编辑器实跑通过！）**：
> ```text
> machine GateController {
>     enum {RED, GREEN} light;     // the signal light shown to cars
>     enum {OPEN, CLOSED} gate;    // OPEN: bar is lifted; CLOSED: bar is lowered
>
>     start normal state LowerGate {
>         light = #RED;
>         gate = #CLOSED;
>     }
>     normal state RaiseGate {
>         light = #GREEN;
>         gate = #OPEN;
>     }
>
>     trans t1 { LowerGate -> RaiseGate }
>     trans t2 { RaiseGate -> LowerGate }
>
>     goal {
>         assert (gate == #OPEN && light == #RED);
>         check for 1,2,3,4 reach (LowerGate, RaiseGate)
>     }
> }
>
> Variables:
> - light (enum {RED, GREEN}): the traffic light signal shown to cars.
> - gate (enum {OPEN, CLOSED}): the position of the railway bar (OPEN = lifted, CLOSED = lowered).
>
> States & Initial State:
> - In LowerGate (train approaching), light is set to #RED and gate to #CLOSED.
> - In RaiseGate (train has left), light is set to #GREEN and gate to #OPEN.
> - Since Cyclone allows exactly one start state and the diagram permits either, LowerGate is
>   chosen as the start state (choosing RaiseGate yields the same reachable state assignments;
>   alternatively, a dummy start state pointing to both states can be used).
>
> Property:
> - "Gate is open and light is red" is specified as: assert (gate == #OPEN && light == #RED);
> - The goal checks paths of length 1 to 4 ending in either state. No such path exists because
>   both variables are updated together in each state, so this hazardous property is not possible.
> ```
