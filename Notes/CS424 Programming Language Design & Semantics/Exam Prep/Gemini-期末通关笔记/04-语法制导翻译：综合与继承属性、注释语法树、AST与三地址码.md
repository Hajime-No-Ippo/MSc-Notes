---
cssclasses: [classnote]
tags: [CS424, 期末通关笔记]
---

# 04 · 语法制导翻译：综合与继承属性、注释语法树、AST 与三地址码

> [!abstract] 零基础导读 · 这一篇帮你拿下什么？
> - **考场含金量**：直接覆盖 **Q3 语义分析的前半壁江山**！Wu 老师 2025–2026 四场卷子，每场 Q3 都有 **6–15 分** 出自本篇的 4 个固定题型，而且几乎**逐字原题复现**：
>   1. 综合属性 vs 继承属性的区别（5–6 分，考过 2 场）
>   2. 台式计算器 `3 * 5 + 4 n` 的注释语法树（8 分，考过 2 场，一模一样的式子！）
>   3. 抽象语法树（AST）定义与举例（6 分，考过 2 场）
>   4. 照翻译规则表把布尔表达式翻成三地址码（10 分，2026-01 Q3(a)）
> - **零基础也能轻松拿捏**：这 4 块背后其实只有**同一套思想**——在语法树的每个结点上挂一张“信息标签（属性）”，沿着树把值、类型或指令算出来！
> - **配套直达**：[[CS424-W6-1.语法制导定义、抽象语法树与依赖图|W6-1 正式笔记]] ｜ [[CS424-W6-2.布尔表达式的中间代码与类型检查入门|W6-2 正式笔记]] ｜ [[CS424-W6-1.速学.两种属性与注释语法树|速学 W6-1]] ｜ [[classnote/CS424/往年题/按主题/05-语法制导翻译与中间代码|往年题 05 · 语法制导翻译与中间代码]]

---

## 1. 先搞懂“为什么”：语法树搭完了，怎么让它“长出数值或代码”？

### 1.1 生活类比：建筑骨架 vs 贴满数据标签的施工图

上一阶段学的语法分析（Q2 的活），只干了一件事：**判断程序合不合语法，并搭出一棵语法树（parse tree）**。

但这棵树就像一栋刚搭好的钢筋骨架——它只知道“结构合不合法”，却**不懂意思**：
- 看到 `3 * 5 + 4 n`，它知道先乘后加，但**算不出结果是 `19`**；
- 看到 `real x, y, z`，它知道后面跟了三个名字，但**没把 `real` 登记到符号表里**；
- 看到 `not (a < b and c < d or e < f)`，它只搭出了树，却**没生成 CPU 能按顺序执行的一条条指令**。

怎么让语法树“长出数值、类型或代码”？编译器用了一个极其巧妙的办法——**语法制导定义（SDD, Syntax-Directed Definition）**。先认清三个核心词：

| 术语 | 大白话含义 | 举个直观例子 |
|---|---|---|
| **属性（Attribute）** | 挂在每个文法符号（树结点）上的“数据字段”，写成 `符号.属性名`；可以是字符串、数、类型、内存位置、对象等任何对翻译有贡献的信息 | `E.val`（表达式 `E` 算出来的数值）、`T.type`（`T` 代表的数据类型）、`E.place`（结果存在哪个临时变量名里） |
| **语义规则（Semantic Rule）** | 写在产生式 `A → α` 旁边、形如 `b = f(c1, c2, ..., ck)` 的“计算公式”，规定属性怎么算 | 给 `E → E1 + T` 配上 `E.val = E1.val + T.val` |
| **语法制导定义（SDD）** | 上下文无关文法的推广：**上下文无关文法 + 每个符号一组属性 + 语义规则** | 相当于给每条建筑规范配上了算料公式 |

> [!note] 顺手分清一对近义词与概念流水线（`sa.pdf p.2–3`）
> - **语法制导定义（SDD）**：高层规格，只把语义规则列在产生式旁边，**藏起实现细节、不写死求值顺序**。
> - **翻译方案（Translation Scheme）**：把语义动作放进花括号 `{ ... }` 里直接嵌在产生式右边，**明确指明求值顺序**，从而露出部分实现细节（例如第 5 节 2026-01 Q3(a) 的三地址码规则表）。工程里两种写法经常混用。
> - **概念流水线**：`输入串 (input string) → 语法树 (parse tree) → 依赖图 (dependency graph) → 语义规则的求值顺序 (evaluation order)`。不过实际编译器往往可以**边分析边求值、一趟做完（single pass）**，不必在内存里显式造出语法树和依赖图。

> [!summary] 总结
> - 语法分析只搭结构，语义分析靠 **SDD = 文法 + 属性 + 语义规则** 在树上算出值、类型或中间代码。
> - 属性写法是 `符号.属性名`，像对象里的成员变量一样，同一个符号在树的不同结点上各自保存一份自己的值。

---

## 2. 必背概念（5–6 分稳拿）：综合属性 vs 继承属性

老师课上强调：**不管你给语言设计多少种花里胡哨的属性（数值、类型、指针、临时变量名），按信息流动方向分，永远只有两大类——综合属性和继承属性！**

### 2.1 生活类比 + 精确定义：向上汇报业绩 vs 向下/横向发通知

想象一家公司有总部（父结点）和各个分公司（子结点、彼此是兄弟结点）：

![[CS424-Week6-1-fig2-两种属性.svg|560]]

1. **综合属性（Synthesised Attribute）——子公司向上汇报业绩**：
   - **怎么算**：一个结点的属性值，**完全由它下面子结点（children）的属性值算出来**。
   - **信息怎么流**：**自底向上（bottom-up）**，从最底下的叶子一层层汇总到树根。
   - **例子**：台式计算器里 `E → E1 + T` 配规则 `E.val = E1.val + T.val`。父亲 `E` 的值，是把左孩子 `E1` 和右孩子 `T` 的值加起来得到的！（下标 `1` 只是为了把产生式右边的 `E1` 和左边的 `E` 区分开，它们都是非终结符 `E`。）
   - **必记衍生词**：只使用综合属性的语法制导定义，叫做 **S 属性定义（S-attributed definition）**。它的最大优点是**可以自底向上一趟（single pass）顺着分析树全部算完**！

2. **继承属性（Inherited Attribute）——总部向下发文 / 隔壁部门横向传话**：
   - **怎么算**：一个结点的属性值，由它**父结点**（parent）和/或**兄弟结点**（siblings）的属性值算出来。
   - **信息怎么流**：**自顶向下**（top-down）或**横向传递**（sideways）。
   - **例子**：声明语句 `real id1, id2, id3`（文法 `D → T L` 表示「一行声明 = 一个类型 `T` + 一串变量名 `L`」，`L → L1 , id`）。类型 `real` 写在最左边 `T` 上，后面三个变量自己根本看不见前面写的啥，必须：
     - 先横向传：`D → T L` 配 `L.in = T.type`（`L` 从**左兄弟 `T`** 拿到类型）；
     - 再往下发：`L → L1 , id` 配 `L1.in = L.in`（孩子 `L1` 从**父亲 `L`** 拿到类型）。

> [!warning] 零基础最容易想歪的地方
> 千万别把这里的**继承属性**（inherited attribute）理解成面向对象（Java/C++）里的「子类继承父类」！在编译原理里，它纯粹指**属性值从父结点或兄弟结点传过来，用来表达当前符号所处的上下文（context）**！

> [!tip] 1 秒分辨综合 vs 继承的必杀技（`sa.pdf p.5` 精确判据）
> 产生式 `A → α` 配语义规则 `b = f(c1, c2, ..., ck)` 时，**只看等号左边 `b` 落在谁身上**：
> - `b` 属于产生式**左边**的符号 `A`（例如 `E → E1 + T` 配 `E.val = ...`）→ **综合属性**！
> - `b` 属于产生式**右边**的某个符号（例如 `D → T L` 配 `L.in = ...`，或 `L → L1 , id` 配 `L1.in = ...`）→ **继承属性**！
> - （像 `print(...)`、`addtype(...)` 这种没有等号的过程调用，龙书会给它补一个看不见的“哑综合属性”方便建依赖图；课件用 `=` 赋值、`==` 比较，龙书第 1 版用 `:=` 赋值、`=` 比较。）

**一张表背熟所有对比要点**：

| 对比维度 | 综合属性（Synthesised Attribute） | 继承属性（Inherited Attribute） |
|---|---|---|
| 值的来源 | 由该结点的**子结点**（children）属性算出 | 由该结点的**父结点**（parent）和/或**兄弟结点**（siblings）属性算出 |
| 信息流向 | **自底向上**（bottom-up）：从叶子汇总到根 | **自顶向下**（top-down）或**横向**（sideways）传递 |
| 典型用途 | 计算表达式的值、表达式的类型、构造 AST 结点 | 把上下文信息（如声明的类型）分发给后续标识符 |
| 必背例子 | `E → E1 + T`：`E.val = E1.val + T.val` | `D → T L`：`L.in = T.type`；`L → L1 , id`：`L1.in = L.in` |
| 速判技巧 | 等号左边 `b` 是产生式**左部**符号 | 等号左边 `b` 是产生式**右部**符号 |

> [!summary] 总结
> - **综合看孩子（自底向上），继承看父兄（自顶向下/横向）**；看语义规则 `b = f(...)` 等号左边在产生式的哪一边，一秒必分对。
> - 只用综合属性的 SDD 叫 **S-attributed definition**，自底向上一趟算完。

---

## 3. 课上必会实战一：台式计算器与注释语法树（8 分原题！）

**2025-01 Q3(c)** 和 **2026-Autumn Q3(b)** 考了两场一模一样的 8 分原题：给一张 7 行的台式计算器规则表，让你对表达式 `3 * 5 + 4 n` 画出**注释语法树**（Annotated Parse Tree）并说明 `val` 怎么算出来。

### 3.1 认识规则表：每个符号都在干嘛？

先看原卷附带的 Table 1 原图：

![[2026-CS424-Autumn-Q3b.png|520]]

我们把表里 7 条产生式就地列清，并给每个第一次出现的符号做好“名片”：
- **`L`**：整行（Line），输入的一行算式。
- **`E`**：表达式（Expression），管**加法 `+`**。
- **`T`**：项（Term），管**乘法** `*`。
- **`F`**：因子（Factor），最小单位，要么是括号括起来的 `( E )`，要么是一个数字 `digit`。
- **`n`**：**行尾换行符（newline）**，不是数学变量！卷面上印成 `3 * 5 + 4n` 只是排版没加粗 `n`，它表示这一行算式结束了。
- **`digit.lexval`**：词法分析器扫描数字时顺手存下来的**词法值**（例如扫到字符 `'3'` 就把数值 `3` 存在 `digit.lexval` 里）。**特别注意：叶子写的是 `digit.lexval`，不是 `digit.val`！**
- **`.val`**：挂在 `E, T, F` 上的**综合属性**，存这一整棵子树算出来的数值。

| 编号 | 产生式 | 语义规则 | 白话翻译 |
|---|---|---|---|
| (1) | `L → E n` | `print(E.val)` | 整行结束时，把算好的 `E.val` 打印出来（`L` 自己不存 `val`） |
| (2) | `E → E1 + T` | `E.val = E1.val + T.val` | 加法：把两个孩子的 `val` 相加 |
| (3) | `E → T` | `E.val = T.val` | 只有一个孩子：原封不动把 `val` 往上抄 |
| (4) | `T → T1 * F` | `T.val = T1.val × F.val` | 乘法：把两个孩子的 `val` 相乘 |
| (5) | `T → F` | `T.val = F.val` | 只有一个孩子：原封不动往上抄 |
| (6) | `F → ( E )` | `F.val = E.val` | 剥掉括号，把里面 `E` 的 `val` 抄上来 |
| (7) | `F → digit` | `F.val = digit.lexval` | 从词法分析器接过数字的原始值 `lexval` |

> [!summary] 总结
> - 表里 7 条规则全只用综合属性 `.val`（是一个标准的 **S-attributed definition**）。
> - `n` 是行尾标记不是变量；最底层的数字叶子属性名叫 `digit.lexval`，别错写成 `digit.val`。

---

### 3.2 零跳步手把手画 `3 * 5 + 4 n` 的注释语法树

什么是**注释语法树（Annotated Parse Tree）**？很简单：**普通语法分析树 + 在每个结点旁边写上它的属性值**！

画题固定分**两步**，绝对不要跳步：

#### 第一步：先把完整的语法分析树画出来（先不管数值）

拆树的铁律：**先算的压在下面，后算的放在上面！**
- `3 * 5 + 4 n` 里，乘法优先级高于加法，所以**最外层的运算是 `+`**。
- 根 `L` 用 `(1) L → E n` 拆出左孩子 `E`（管 `3 * 5 + 4`）和右孩子 `n`。
- 这个 `E` 里有加号，用 `(2) E → E1 + T` 拆成：左孩子 `E1`（管 `3 * 5`）、`+`、右孩子 `T`（管 `4`）。
- 左边管 `3 * 5` 的 `E1` 里没有加号了，必须用 `(3) E → T` 降一层变成 `T`，再用 `(4) T → T1 * F` 拆成 `T1`（管 `3`）、`*`、`F`（管 `5`）。
- 剩下的单个数字一律老老实实走单链：`T → F → digit`（绝不能跳过 `T` 或 `F` 偷懒直连！）。

搭出来的骨架如下：

```text
L                          (1) L → E n           整行
├── E                      (2) E → E1 + T        管 3 * 5 + 4
│   ├── E                  (3) E → T             管 3 * 5
│   │   └── T              (4) T → T1 * F        管 3 * 5
│   │       ├── T          (5) T → F             管 3
│   │       │   └── F      (7) F → digit         管 3
│   │       │       └── digit (lexval = 3)
│   │       ├── *
│   │       └── F          (7) F → digit         管 5
│   │           └── digit (lexval = 5)
│   ├── +
│   └── T                  (5) T → F             管 4
│       └── F              (7) F → digit         管 4
│           └── digit (lexval = 4)
└── n
```

#### 第二步：从叶子往根（自底向上）9 步把 `val` 全填上！

因为 `val` 全是综合属性，**必须等所有孩子算完，才能算父亲**。按从左到右、从下往上，整棵树正好 **9 步** 算完（已由 Python 脚本核验无误）：

| 步 | 正在算哪个结点 | 它管输入的哪一段 | 用的产生式 | 照语义规则算出的标注 |
|---|---|---|---|---|
| 1 | 最左边的 `F` | `3` | `F → digit` | `F.val = digit.lexval = 3` |
| 2 | 最左边的 `T` | `3` | `T → F` | `T.val = F.val = 3` |
| 3 | 中间的 `F` | `5` | `F → digit` | `F.val = digit.lexval = 5` |
| 4 | 乘法处的 `T` | `3 * 5` | `T → T1 * F` | `T.val = T1.val × F.val = 3 × 5 = 15` |
| 5 | 加号左边的 `E` | `3 * 5` | `E → T` | `E.val = T.val = 15` |
| 6 | 最右边的 `F` | `4` | `F → digit` | `F.val = digit.lexval = 4` |
| 7 | 加号右边的 `T` | `4` | `T → F` | `T.val = F.val = 4` |
| 8 | 最顶上的 `E` | `3 * 5 + 4` | `E → E1 + T` | `E.val = E1.val + T.val = 15 + 4 = 19` |
| 9 | 树根 `L` | `3 * 5 + 4 n` | `L → E n` | 执行 `print(E.val)`，**打印 `19`**（`L` 旁不写 `val`） |

把这 9 步的结果全标到树上，就得到了考场标准满分的**注释语法树**（龙书第 1 版图 5.3 原图）：

![[龙书1版-图5.3.jpg|560]]

> [!tip] 交卷前 5 秒自查清单（8 分一分不丢）
> - 数一数带 `.val` 的结点：正好 **8 个**（3 个 `F`、3 个 `T`、2 个 `E`），单链传递节点 `T → F`、`E → T` **一个都不能省**！
> - 最下面 3 片叶子标的是 `digit.lexval = 3`、`= 5`、`= 4`。
> - 根 `L` 和叶子 `n` 旁边**不写 `val`**，顶部 `E.val = 19`。

> [!summary] 总结
> - 画注释语法树固定两步：① 按“先算的在下、后算的在上”搭全语法树（不漏单链 `E → T`、`T → F`）；② 从叶子往根 9 步算完 `val` 并标在结点旁。
> - `3 * 5 + 4 n` 最终在根 `L` 打印 `19`。

---

### 3.3 换个方向看继承属性：声明 `D → T L` 怎么把类型往下传

刚才的台式计算器是“一路往上汇报”（纯综合属性）。现在看课上第二个经典例题——**变量声明 `real id1, id2, id3`**，体会继承属性怎么“一路往下派发”！（往年答“综合 vs 继承区别”时，拿它当继承属性的例子最专业！）

先看龙书第 1 版图 5.4 的 5 条规则（书上的 `:=` 和课件/卷面的 `=` 是同一回事）：

![[龙书1版-图5.4.jpg|480]]

| 编号 | 产生式 | 语义规则 | 白话与属性类型 |
|---|---|---|---|
| (1) | `D → T L` | `L.in = T.type` | **继承属性**：`L` 从左兄弟 `T` 接过类型 |
| (2) | `T → int` | `T.type = integer` | **综合属性**：看见关键字 `int` 记成 `integer` |
| (3) | `T → real` | `T.type = real` | **综合属性**：看见关键字 `real` 记成 `real` |
| (4) | `L → L1 , id` | `L1.in = L.in; addtype(id.entry, L.in)` | **继承属性**下传给 `L1`，同时把当前 `id` 登记进符号表 |
| (5) | `L → id` | `addtype(id.entry, L.in)` | 用已经传下来的 `L.in` 把最后一个 `id` 登记进符号表 |

其中 **`addtype(id.entry, L.in)`** 是往**符号表**（Symbol Table，底层是哈希表）里写一笔记录：`id.entry` 是变量名在表里的入口位置，`L.in` 是要登记的类型。（注：`sa.pdf p.9` 指出，声明其实也能硬改写成纯综合属性，但用继承属性更自然！）

**5 步走一遍 `real id1, id2, id3`**（因为 `L → L1 , id` 每次从右头剥下一个 `id`，所以 `id3` 在最上面、`id1` 在最下面）：
1. 左边 `T → real` 向上算出综合属性 **`T.type = real`**。
2. 根 `D → T L` 横向传递，把 `real` 塞进兄弟的继承属性 **`L.in = real`**。
3. 顶层 `L → L1 , id3`：一边把 `real` 往下传给孩子 `L1.in = real`，一边调用 `addtype(id3.entry, real)` 登记 `id3`。
4. 中层 `L1 → L2 , id2`：一边把 `real` 往下传给 `L2.in = real`，一边调用 `addtype(id2.entry, real)` 登记 `id2`。
5. 底层 `L2 → id1`：直接拿刚传下来的 `L2.in = real`，调用 `addtype(id1.entry, real)` 登记 `id1`！

对照龙书第 1 版图 5.5：左边 `T.type = real` 是综合的，右边一串 `L.in = real` 全是继承往下传的！

![[龙书1版-图5.5.jpg|480]]

> [!note] 课堂补全（`sa.pdf p.14–18`）：依赖图、不能有环与拓扑排序（两大课上例题）
> 如果一棵树里既有综合属性又有继承属性，怎么定出合法的顺序执行步骤？
> - **依赖图（Dependency Graph）**：每个属性画一个结点；若属性 `b` 依赖属性 `c`（`b = f(..., c, ...)`），画一条从 `c` 指向 `b` 的有向边 **`c → b`**（`mi → mj` 表示 `mi` **必须先算**；像 `addtype` 这种过程调用先补一个哑综合属性 `b` 再连边）。
> - **例 I（`sa.pdf p.15` 最小三结点图）**：产生式 **`E → E₁ + E₂`** 配规则 `E.val = E₁.val + E₂.val` → **3 个结点、2 条边**：`E₁.val → E.val` 和 `E₂.val → E.val`（左右孩子谁先算都行）。
> - **绝对不能有环（must be acyclic / DAG）**：例如 `A → B` 配 `A.s = B.i` 和 `B.i = A.s + 1`（一个综合、一个继承，各自看都没错，合在一起却绕出环 `A.s ↔ B.i`），这种定义叫**循环的（circular）**，永远算不完！
> - **例 II（`sa.pdf p.17` 声明 `real id1, id2, id3` 的拓扑排序）**：整张依赖图共 **10 个结点、9 条边**（结点 `1–3` 是词法分析器给的 `id1.entry`–`id3.entry`，结点 `4` 是 `T.type`，`5 / 7 / 9` 是三层 `L.in`，`6 / 8 / 10` 是三次 `addtype` 的哑属性），每条边从小号指向大号，所以按编号去掉已由词法分析器提供的 `1–3`，正好得到 **7 行求值顺序**（从右往左先填 `id3`，再填 `id2`、`id1`）：
>   ```text
>   a4 = real;
>   a5 = a4;
>   addtype(id3.entry, a5);
>   a7 = a5;
>   addtype(id2.entry, a7);
>   a9 = a7;
>   addtype(id1.entry, a9);
>   ```
> - **顺带了解三类求值方法（`sa.pdf p.18`）**：① **语法树方法**（Parse-tree methods）在编译时做拓扑排序（遇环才失败）；② **基于规则的方法**（Rule-based methods）在造编译器时预先定死每条产生式的求值次序；③ **不管规则的方法**（Oblivious methods）直接按语法分析顺序求值，会限制可实现的 SDD 范围。

> [!summary] 总结
> - 声明 `D → T L` 混用了两种属性：`T.type` 是综合属性（由关键字决定），`L.in` 是继承属性（先从兄弟 `T` 拿，再沿 `L → L1 , id` 一层层下传，并调 `addtype` 写入符号表）。
> - 依赖图里 `c → b` 表示 `c` 先于 `b` 计算，图必须无环；`E → E₁ + E₂` 为 3 结点 2 边，`real id1, id2, id3` 为 10 结点 9 边、拓扑排序出 7 行（从 `id3` 到 `id1`）。

---

## 4. 课上必会实战二：抽象语法树（AST）vs 具体语法树（6 分原题！）

**2025-Autumn Q3(a)** 和 **2026-Autumn Q3(a)** 连考两场完全相同的 6 分原题：
> *What is an abstract syntax tree? Please give an example of an abstract syntax tree.*

### 4.1 为什么具体语法树“太胖”？AST 到底砍掉了什么？

回头看看第 3 节 `3 * 5 + 4 n` 那棵语法分析树——区区 3 个数字、2 个运算符，整棵树竟然膨胀到了 **15 个结点**！里面塞满了 `L, E, T, F` 这些非终结符（如果式子里有括号，还会多出一堆 `(` 和 `)` 叶子）。

可仔细想想：**一旦语法分析结束，我们确认了算式合法、也确定了先乘后加的层次结构，那些 `E, T, F` 和括号还有用吗？**
完全没用！它们只是搭房子时的“脚手架”。把脚手架通通拆掉，**只留下运算符当内部结点、操作数当叶子结点**，15 个结点瞬间瘦身成 **5 个结点**——这就是**抽象语法树（AST, Abstract Syntax Tree）**！

![[龙书1版-p288-语法树.jpg|240]]

> [!important] 必背定义（`sa.pdf p.11` & 龙书第 1 版 p.287，考场直接默写！）
> - **龙书 + 课件完整高分表述**：**Abstract Syntax Tree (AST)**: a condensed form of a parse tree in which **each interior node represents an operator** and **the children of the node represent the operands**.
> - **注（`sa.pdf p.11` 原文精简句）**：*"Abstract Syntax Tree: each node represents an operator and the children of the node represent the operands."*（严格说内部结点才是运算符、叶子是操作数，答题写 `each interior node` 最严谨！）

相对地，原本保留了所有非终结符和括号的完整语法分析树，叫做**具体语法树（Concrete Syntax Tree / Parse Tree）**，它底层的文法叫做这门语言的**具体语法（Concrete Syntax）**（`sa.pdf p.11`）。一张表看懂两者区别：

| 对比项 | 具体语法树（Parse Tree / Concrete Syntax Tree） | 抽象语法树（AST / Abstract Syntax Tree） |
|---|---|---|
| 内部结点放什么 | 非终结符（`E, T, F, L ...`） | **运算符**（`+, -, *, ...`） |
| 叶子结点放什么 | 所有终结符（包含数字、变量、运算符、括号、换行 `n`） | **只有操作数（数字或标识符）** |
| 括号和单链 `E → T` | 全部保留 | **全部砍掉**（运算顺序已由树的上下层次表达！） |
| 体积与用途 | 臃肿；用于展示文法推导过程 | 精简紧凑；用于后续语义分析、类型检查与代码生成 |

**课上经典考场例子：画 `9 - 5 + 2` 的抽象语法树！**
- `-` 和 `+` 优先级相同，且**从左往右结合（left-associative）**，所以 `9 - 5 + 2` 意思是 `(9 - 5) + 2`。
- **先算的压在下面，后算的放在上面**：最后做的是 `+`，所以**树根是 `+`**！
- `+` 的左孩子是代表 `9 - 5` 的子树（根为 `-`，孩子为 `9` 和 `5`），右孩子是叶子 `2`。

![[CS424-Week6-1-fig5-抽象语法树.svg|480]]

纯文本手画版（考卷直接照这个画，干干净净 5 个结点）：

```text
        +
       / \
      -   2
     / \
    9   5
```

> [!warning] 考场必避两大致命坑
> 1. **千万别把 `E, T, F` 画进 AST 里**！一旦出现非终结符，那就画成具体语法树了，直接扣分。
> 2. **`9 - 5 + 2` 的树根一定是 `+` 不是 `-`**！如果把 `-` 放在根、`+` 放右孩子，那就成了 `9 - (5 + 2) = 2`，违背了左结合，算出来不是 `6`！

> [!summary] 总结
> - **AST = 砍掉非终结符和括号的精简语法树**：内结点是运算符，孩子是操作数。
> - 记死课上例子 `9 - 5 + 2`：左结合所以 `+` 为根，左子树 `- (9, 5)`，右孩子 `2`，共 5 个结点，值为 `6`。

---

### 4.2 AST 是怎么用语义规则建出来的？（`mknode` 与 `mkleaf`）

编译器怎么自动造出这棵 AST？还是用 **SDD（纯综合属性）**！给 `E` 和 `T` 挂一个综合属性 **`nptr`**（node pointer，指向树结点的指针），用两个造结点函数自底向上拼装：
- **`mknode(op, left, right)`**：造一个标号为运算符 `op` 的内部结点，连上左右两棵子树，返回指向新结点的指针。
- **`mkleaf(num, val)`** / **`mkleaf(id, entry)`**：造一个数字或标识符叶子结点，返回指针。

看课上 p.12（龙书图 5.9）的 6 条建树规则表：

| 产生式 | 语义规则 | 白话 |
|---|---|---|
| `E → E1 + T` | `E.nptr = mknode('+', E1.nptr, T.nptr)` | 造一个 `+` 内结点，左右挂上孩子的树 |
| `E → E1 - T` | `E.nptr = mknode('-', E1.nptr, T.nptr)` | 造一个 `-` 内结点 |
| `E → T` | `E.nptr = T.nptr` | 直接把指针传上去（**顺手折叠掉了单链！**） |
| `T → ( E )` | `T.nptr = E.nptr` | 直接把括号里的指针传上去（**顺手吞掉了括号！**） |
| `T → id` | `T.nptr = mkleaf(id, id.entry)` | 造一个变量叶子 |
| `T → num` | `T.nptr = mkleaf(num, num.val)` | 造一个数字叶子 |

**5 步自底向上造出 `9 - 5 + 2` 的 AST**（课上 `9 - 5 + 2` 的具体语法树有 11 个结点，AST 仅 5 个结点；已由 Python 验算）：

```text
p1 = mkleaf(num, 9)            造叶子 9
p2 = mkleaf(num, 5)            造叶子 5
p3 = mknode('-', p1, p2)       造减法子树 (9 - 5)
p4 = mkleaf(num, 2)            造叶子 2
p5 = mknode('+', p3, p4)       造根结点 '+'，p5 指向整棵 AST 的根！
```

> [!note] 课件 `sa.pdf p.13` 补充：带标识符的原页例子 `a - 4 + c` & 印错提醒
> - **原页例子 `a - 4 + c`**（展示 `mkleaf(id, ...)` 的用法，同样 5 步后序）：`p1 = mkleaf(id, entry_a)` → `p2 = mkleaf(num, 4)` → `p3 = mknode('-', p1, p2)` → `p4 = mkleaf(id, entry_c)` → `p5 = mknode('+', p3, p4)`（根为 `+`）。
> - **原页小印错**：`sa.pdf p.13` 正文把标识符叶子误印成了 `mkleaf(op, entry)`，而 `p.12` 规则表正确写着 `mkleaf(id, id.entry)`——做题一律照表写 **`mkleaf(id, id.entry)`**！

> [!summary] 总结
> - 构造 AST 同样是纯综合属性（`nptr` 存结点指针）：`mkleaf` 造操作数叶子，`mknode` 造运算符内结点。
> - `E → T` 和 `T → ( E )` 只拷贝指针不造新结点，正是它们把非终结符和括号从 AST 里干净地消掉了。

---

## 5. 中间代码：三地址码（TAC）与布尔表达式翻译（2026-01 Q3(a) 10 分原题！）

走到这一步，语法分析、语义分析都准备就绪，接下来进入**中间代码生成（Intermediate Code Generation）**——把一棵树“摊平”成一串顺序执行的指令！

### 5.1 什么是三地址码（Three-Address Code, TAC）？

**问题**：CPU 看不懂“树”，CPU 只会从第 100 行、第 101 行、第 102 行……一条一条往下跑（碰到 `goto` 就跳到指定行号）。那为什么不直接把树翻成 x86/ARM 汇编？
因为不同电脑芯片的汇编完全不同！编译器先翻成一种**很像汇编、但和具体机器无关**的通用指令——**中间表示（IR）**，最经典的就是**三地址码（Three-Address Code, TAC）**。

记住三地址码的**两条铁律**：
- 每条指令**最多只有 1 个运算符**（不能把 `(a + b) * c` 挤在一行里，必须拆开！）。
- 每条指令**最多出现 3 个地址/变量名**（1 个存结果 + 最多 2 个操作数），所以叫“三地址”。

常见 5 种指令长这样：

| 通用形式 | 本篇里的具体例子 | 意思 |
|---|---|---|
| `x = y op z` | `a3 = a1 and a2` | 双目运算，结果存 `x` |
| `x = op y` | `a6 = not a5` | 单目运算，结果存 `x` |
| `x = y` | `a1 = 0` | 简单赋值 |
| `if x relop y goto n` | `if a < b goto 103` | 条件跳转：比较成立就跳去第 `n` 条指令 |
| `goto n` | `goto 104` | 无条件跳转：直接跳去第 `n` 条指令 |

**第一次见翻译规则表里的 5 个关键记号，先认清再往下走**：
- **`E.place`**：综合属性，存的是“这个表达式的真假结果**放在哪个变量名里**”（例如 `a1`）。**注意：`E.place` 是变量的名字，不是 0 或 1 本身！**
- **`newtemp`**：每次调用它，就发一个**全新的、绝不重复的临时变量名**（`a1, a2, a3, ...` 或 `t1, t2, t3, ...`）。
- **`nextstat`**：**下一条即将发出的指令的行号**（例如从 `100` 起算）。它是个会动的计数器——**每发一条指令，`nextstat` 自动加 1**！
- **`relop`**：关系运算符（relational operator），比如 `<`, `<=`, `>`, `>=`, `=`, `!=`；`relop.op` 就是具体那个符号。
- **带双引号的词**（`"if"`, `"goto"`, `"="`, `"0"`, `"1"`, `"and"`, `"or"`, `"not"`）：意思是**原封不动按字面写进输出指令**；没带引号的（如 `E.place`, `nextstat + 3`）要替换成真实的变量名和算出来的行号！

> [!summary] 总结
> - 三地址码每条最多 1 个运算符、最多 3 个名字，是把树摊平成顺序指令的通用中间代码。
> - `E.place` 是存结果的临时变量**名**，`newtemp` 依次发新名不复用，`nextstat` 是当前要发出的指令行号且每发一条自动 `+1`。

---

### 5.2 100% 对齐真题 Table 1：布尔表达式的 4 条数值翻译规则

先看 **2026-01 Q3(a) 原卷配图 Table 1**（与 W6-2 课上投影、龙书第 1 版图 8.20 完全一致）：

![[2026-CS424-January-Q3a.png|540]]

这套规则采用的是**数值表示法（Numerical Representation）**：用 **`1` 表示真（true）**、**`0` 表示假（false）**，把每个子表达式算出的 `0` 或 `1` 存进自己的临时变量 `E.place` 里！

逐行读透这 4 条规则：

| 产生式 | 卷面翻译规则（Table 1 逐字） | 生成几条 | 白话怎么写（设新临时名为 `t`，本段起始行号为 `N`） |
|---|---|---|---|
| `E → E1 or E2` | `{ E.place = newtemp; E.place "=" E1.place "or" E2.place }` | **1 条** | 申请新名 `t`，写：`t = 左孩子名 or 右孩子名` |
| `E → E1 and E2` | `{ E.place = newtemp; E.place "=" E1.place "and" E2.place }` | **1 条** | 申请新名 `t`，写：`t = 左孩子名 and 右孩子名` |
| `E → not E1` | `{ E.place = newtemp; E.place "=" "not" E1.place }` | **1 条** | 申请新名 `t`，写：`t = not 孩子名` |
| `E → id1 relop id2` | `{ E.place = newtemp; "if" id1.place relop.op id2.place "goto" nextstat + 3; E.place "=" "0"; "goto" nextstat + 2; E.place "=" "1" }` | **4 条** | 一次发 4 条指令算出 `0` 或 `1`（下面重点拆解！） |

（龙书补充 3 条，不在四行表里、做题遇到才用：① 括号 `E → ( E1 )`：**不发任何指令**，直接 `E.place = E1.place` 沿用孩子名字；② `E → true`：`E.place = newtemp; E.place = 1`；③ `E → false`：`E.place = newtemp; E.place = 0`。）

#### 核心拆解：为什么 `id1 relop id2`（例如 `a < b`）要发 4 条指令？两处 `nextstat` 怎么算？

机器没有一条现成指令能直接把 `a < b` 变成 `0` 或 `1`，必须翻译成 `if a < b then t = 1 else t = 0`。设这 4 条指令从行号 **`N`** 开始写（比如 `N = 100`）：

| 第几条 | 实际行号 | 发出的指令 | 发这条时 `nextstat` 是几？ | 实际算出的跳转目标 | 干嘛的 |
|---|---|---|---|---|---|
| 1 | `N` (`100`) | `if a < b goto N+3` | **`N`** (`100`) | `nextstat + 3` = **`N+3`** (`103`) | 若 `a < b` 成立，直接跳去真分支置 `1` |
| 2 | `N+1` (`101`) | `t = 0` | `N+1` (`101`) | 不跳 | 若不成立，顺着走下来，把 `t` 置为 `0` |
| 3 | `N+2` (`102`) | `goto N+4` | **`N+2`** (`102`) | `nextstat + 2` = **`N+4`** (`104`) | **关键！** 跳过第 4 条真分支，直奔下一段开头！ |
| 4 | `N+3` (`103`) | `t = 1` | `N+3` (`103`) | 不跳 | 真分支落脚点：把 `t` 置为 `1` |

> [!caution] 全题最致命的陷阱：`N+2` 这一行千万别写成 `goto N+3`！
> 为什么规则表第 1 条写 `nextstat + 3`，第 3 条却写 `nextstat + 2`，结果第 3 条反而跳得更远？
> **因为每发一条指令，`nextstat` 都会涨 1！**
> - 发第 1 条（行 `100`）时，`nextstat = 100`，`100 + 3 = 103`（正好落在本段最后一条 `t = 1`）。
> - 发第 3 条（行 `102`）时，`nextstat` 已经变成 `102` 了！所以 `102 + 2 = 104`（正好跳过 `103`，落到**下一段的第一条**）。
> - 如果手滑把 `102` 写成 `goto 103`，那么当 `a < b` 为假时，先执行 `101: a1 = 0`，紧接着 `102` 又跳进 `103: a1 = 1`，结果 `a1` 永远是 `1`！
>
> **背死这句口诀**：**第 1 条跳本段尾巴（`N+3`），第 3 条跳下段开头（`N+4`）！**

> [!warning] 超重要避坑提醒：数值表示（考试考这个！）vs 短路控制流（别写串！）
> 如果你以前在别的教材里见过布尔表达式的**短路求值 / 控制流翻译（Jumping Code）**（用 `B.true`, `B.false`, `newlabel()`，看到 `or` 左边为真就直接跳走、不算右边）：
> - **CS424 课上（W6-2）和 2026-01 Q3(a) 原题 Table 1 考的不是短路跳转，而是上面的「数值表示法」**（`E.place`, `newtemp`, `nextstat`，用 `1`/`0` 存真假）！
> - 在数值表示法下，**`or` 和 `and` 绝不短路**——无论左边真假，右边的比较指令**必须老老实实全部生成出来**！

> [!summary] 总结
> - 2026-01 Q3(a) 考的是数值表示四条规则：`or`/`and`/`not` 各发 1 条，`id1 relop id2` 一次发 4 条。
> - 4 条比较指令口诀（从 `N` 起）：`N` 行条件跳 **`N+3`**，`N+1` 行置 `0`，`N+2` 行无条件跳 **`N+4`**，`N+3` 行置 `1`。
> - 数值表示**不短路**，两边全要算；括号只管树形，不发指令。

---

### 5.3 零跳步全流程实战：翻译 `not (a < b and c < d or e < f)`

下面把 W6-2 课件 `sa.pdf p.20` & 课上白板原例 **`not (a < b and c < d or e < f)`**（从行号 `100` 开始）用固定 **4 步模板** 从头走到尾！

#### 第 1 步：按优先级画语法树（先算在下，后算在上）

布尔运算符优先级从高到低：
1. **关系比较 `relop`**（如 `a < b`）最高，自成一个叶子整体；
2. **`not`** 其次；
3. **`and`** 第三；
4. **`or`** 最低；同级从左往右结合，有括号先算括号里。

看原式 `not (a < b and c < d or e < f)`：括号里先算 `and` 再算 `or`，最后括号外面取 `not`，等价于：
`not ( (a < b and c < d) or (e < f) )`

#### 第 2 步：后序遍历给每个 `E` 结点起一个临时变量名（`a1`–`a6`）

按「先左子树、再右子树、再自己」依次编号（注意：`a1`–`a6` 是新申请的临时变量，和原式里的 `a` 没关系！）：

```mermaid
flowchart TB
    n6["not → a6"] --> n5["or → a5"]
    n5 --> n3["and → a3"]
    n5 --> n4["e 小于 f → a4"]
    n3 --> n1["a 小于 b → a1"]
    n3 --> n2["c 小于 d → a2"]
```

- 左子树：`a < b` 是 `a1`，`c < d` 是 `a2`，它们的父亲 `and` 是 `a3`；
- 右子树：`e < f` 是 `a4`；
- 往上汇总：`or` 是 `a5`，根 `not` 是 `a6`（整个表达式的最终真假值存在 `a6` 里）。

#### 第 3 步：定发指令的先后顺序

唯一的硬约束：**孩子的指令必须写在父亲前面**（这样父亲用到孩子的名字时，它已经被算好了）。
按课上和龙书最清爽的排法：**先把 3 个比较从左到右发完（`a1`, `a2`, `a4`，占 `100`–`111`），再按从下往上合并 `and`（`a3`）、`or`（`a5`）、`not`（`a6`）（占 `112`–`114`）**！

> [!note] 小疑问：`a4` 怎么发在 `a3` 前面？
> 没毛病！`a3` 是 `a1 and a2`，`a4` 是 `e < f`，它们互相不依赖，先后顺序随便调。名字编号只表明「这个结点的结果放哪」，只要孩子在父亲前面就完全合法。（如果你习惯边后序遍历边发码，让 `108` 先发 `a3 = a1 and a2`，再让 `109`–`112` 发 `e < f`，也是 100% 正确的程序，考试选一种保持前后一致即可，推荐直接按课上的「先写完比较」写法！）

#### 第 4 步：从 `100` 起逐条写完 15 条指令（已由 Python 穷举全部 8 种真假组合 100% 校验！）

总共 3 个比较 × 4 条 + 3 个逻辑运算 × 1 条 = **15 条指令（`100`–`114`）**：

| 行号 | 三地址码指令 | 由哪条产生式生成 | 白话含义 |
|---|---|---|---|
| `100` | `if a < b goto 103` | `E → id1 relop id2`（`a1`） | 若 `a < b` 成立，跳到 `103` 把 `a1` 置 `1` |
| `101` | `a1 = 0` | 同上 | 不成立，`a1` 置 `0` |
| `102` | `goto 104` | 同上 | 跳过 `103`，直接去算下一个比较 |
| `103` | `a1 = 1` | 同上 | 成立，`a1` 置 `1` |
| `104` | `if c < d goto 107` | `E → id1 relop id2`（`a2`） | 若 `c < d` 成立，跳到 `107` 把 `a2` 置 `1` |
| `105` | `a2 = 0` | 同上 | 不成立，`a2` 置 `0` |
| `106` | `goto 108` | 同上 | 跳过 `107`，去算第三个比较 |
| `107` | `a2 = 1` | 同上 | 成立，`a2` 置 `1` |
| `108` | `if e < f goto 111` | `E → id1 relop id2`（`a4`） | 若 `e < f` 成立，跳到 `111` 把 `a4` 置 `1` |
| `109` | `a4 = 0` | 同上 | 不成立，`a4` 置 `0` |
| `110` | `goto 112` | 同上 | 跳过 `111`，进入逻辑合并段 |
| `111` | `a4 = 1` | 同上 | 成立，`a4` 置 `1` |
| `112` | `a3 = a1 and a2` | `E → E1 and E2` | 算 `a < b and c < d` |
| `113` | `a5 = a3 or a4` | `E → E1 or E2` | 算 `(a < b and c < d) or e < f` |
| `114` | `a6 = not a5` | `E → not E1` | 取反，整条表达式结果存入 `a6`！ |

**代一组数 10 秒验算（考场自查防错神器）**：设 `a=5, b=2`（假）、`c=3, d=4`（真）、`e=6, f=5`（假）。
- 原式直算：`not (假 and 真 or 假) = not (假) = 真 (1)`。
- 顺着上面 15 条指令跑：`100` 不跳 → `101` 得 `a1=0` → `102` 跳 `104`（成功跳过 `103`！）→ `104` 成立跳 `107` 得 `a2=1` → `108` 不跳 → `109` 得 `a4=0` → `110` 跳 `112` → `112` 得 `a3 = 0 and 1 = 0` → `113` 得 `a5 = 0 or 0 = 0` → `114` 得 `a6 = not 0 = 1`！完全一致！

**顺便看一眼龙书同型例（例 8.3，图 8.21）**：`a < b or c < d and e < f`（没有括号、没有 `not`，`and` 优先于 `or`，共 3×4 + 2 = **14 条**指令，临时名用 `t1`–`t5`，书上的 `:=` 就是 `=`）：

![[龙书1版-图8.21.jpg|520]]

> [!summary] 总结
> - 翻译布尔表达式 4 步模板：① 按优先级（`relop > not > and > or`）画树；② 每个 `E` 结点起一个新临时名；③ 孩子先于父亲（推荐先把全部比较写完，再写逻辑合并）；④ 从 `100` 起套表发码（每个比较 4 条，每个逻辑运算 1 条）。
> - 课上不会要求把三地址码继续翻成汇编，写到三地址码为止即可。

---

## 6. 考前速查卡与自测通关

### Q3 前半四大题型一页速查表

| 考点 | 往年分值与场次 | 一句话核心口诀 | 交卷自查数 |
|---|---|---|---|
| **综合 vs 继承属性** | 5–6 分（2 场） | 综合看孩子（自底向上）、继承看父兄（自顶向下/横向）；看等号左边在产生式哪边 | 两句定义 + 各配 1 个例子 + 一句对比 |
| **注释语法树** | 8 分（2 场） | 先搭全树（不漏 `E → T`, `T → F`），再自底向上 9 步填 `val` | `3 * 5 + 4 n` 有 **8 个带 `val` 结点**，顶层 `E.val = 19`，叶子写 `digit.lexval` |
| **抽象语法树 AST** | 6 分（2 场） | 砍掉非终结符和括号，内结点是运算符、孩子是操作数 | `9 - 5 + 2` 根是 **`+`**（共 5 结点，值 6），树里不准出现 `E/T/F` |
| **布尔三地址码 TAC** | 10 分（1 场） | 数值表示不短路；`relop` 四条（跳 `N+3`、置 `0`、跳 `N+4`、置 `1`），`and/or/not` 各一条 | 每条用到的临时变量前面都已赋值；每条 `goto` 绝不跳回本段 `t = 1` |

> [!warning] 考前高频避坑 6 条
> 1. 继承属性定义里别只写“父结点”，**父结点和/或兄弟结点**（parent and/or siblings）都要写！
> 2. 注释语法树叶子写 **`digit.lexval`**，绝不写 `digit.val`；`L` 和 `n` 旁不写 `val`。
> 3. AST 例子 `9 - 5 + 2` 根是 **`+`** 不是 `-`；树里绝不能画出 `E, T, F` 或括号。
> 4. 三地址码比较段的第 3 条（行 `N+2`）一定是 **`goto N+4`**（跳过真分支），绝不是 `goto N+3`！
> 5. 2026-01 Q3(a) 用的是**数值表示法**，`or` 和 `and` 两边全要翻译，**不要按短路求值省掉右边**。
> 6. 如果考场上三地址码大题又像 2026-01 那样漏印要翻译的语句，**在答卷第一行先自己写明你翻译的语句**（直接拿课上的 `not (a < b and c < d or e < f)`），再照 4 步写完！

### 折叠自测（先不看答案自己动笔！）

> [!question]- 自测 1：判断下面 4 条语义规则中，等号左边的属性分别是综合属性还是继承属性？
> (a) `T → int` 配 `T.type = integer`
> (b) `D → T L` 配 `L.in = T.type`
> (c) `E → E1 + T` 配 `E.nptr = mknode('+', E1.nptr, T.nptr)`
> (d) `L → L1 , id` 配 `L1.in = L.in`
>
> **解答**：用「看等号左边在产生式哪边」必杀技：
> - (a) **综合属性**：`T` 在产生式左边，值由下面的关键字 `int` 定。
> - (b) **继承属性**：`L` 在产生式右边，值从左兄弟 `T` 传过来。
> - (c) **综合属性**：`E` 在产生式左边，值由两个孩子的 `nptr` 造出来。
> - (d) **继承属性**：`L1` 在产生式右边，值从父亲 `L` 传下来。

> [!question]- 自测 2（注释语法树换式子）：按第 3 节的 7 条台式计算器规则，写出下面两个式子的求值顺序与最终打印结果：(1) `3 + 4 * 5 n`；(2) `( 2 + 3 ) * 4 n`。
> **解答**（已由 Python 验算）：
> - **(1)** `3 + 4 * 5 n`：最外层是 `+`（`E → E1 + T`，`E1` 管 `3`，`T` 管 `4 * 5`）。自底向上 9 步：
>   1. `F.val = digit.lexval = 3` → 2. `T.val = 3` → 3. 左 `E.val = 3`
>   4. `F.val = 4` → 5. `T.val = 4` → 6. `F.val = 5` → 7. 右 `T.val = 4 × 5 = 20`
>   8. 顶 `E.val = 3 + 20 = 23` → 9. `L → E n` 打印 **`23`**！
> - **(2)** `( 2 + 3 ) * 4 n`：括号把加法包进了最底层的因子 `F → ( E )`，所以最外层运算是 `*`（`E → T` → `T → T1 * F`，`T1` 管 `( 2 + 3 )`，`F` 管 `4`）。自底向上：
>   先算括号里的 `E`：`2 → F(2) → T(2) → E(2)`，`3 → F(3) → T(3)`，`E = 2 + 3 = 5` → 用规则 (6) `F → ( E )` 抄出 `F.val = 5` → `T1.val = 5` → 右边 `F.val = 4` → `T.val = 5 × 4 = 20` → `E.val = 20` → 根 `L` 打印 **`20`**！

> [!question]- 自测 3（AST 换式子）：画出 `9 - ( 5 + 2 )` 的抽象语法树，括号要不要画进树里？
> **解答**：**括号不画进 AST！** 括号只是改变运算顺序，让 `5 + 2` 先算、压在下面，所以这次的树根是 `-`，右子树是 `+`（值为 `9 - 7 = 2`）：
> ```text
>     -
>    / \
>   9   +
>      / \
>     5   2
> ```

> [!question]- 自测 4（三地址码换式子与换起始编号）：照 Table 1 的 4 条规则翻译：(1) `(a < b or c < d) and not e < f`（从 `100` 开始）；(2) `not (x > y)`（从 `200` 开始）。
> **解答**（已由 Python 穷举全部真假组合验算）：
> - **(1) `(a < b or c < d) and not e < f`**（15 条，`100`–`114`）：
>   树形：根为 `and`（`a6`）；左孩子 `or`（`a3`，孩子 `a<b` 为 `a1`、`c<d` 为 `a2`）；右孩子 `not`（`a5`，孩子 `e<f` 为 `a4`）。先发 3 个比较，再发合并段：
>   ```text
>   100: if a < b goto 103
>   101: a1 = 0
>   102: goto 104
>   103: a1 = 1
>   104: if c < d goto 107
>   105: a2 = 0
>   106: goto 108
>   107: a2 = 1
>   108: if e < f goto 111
>   109: a4 = 0
>   110: goto 112
>   111: a4 = 1
>   112: a3 = a1 or a2
>   113: a5 = not a4
>   114: a6 = a3 and a5
>   ```
> - **(2) `not (x > y)`**（5 条，`200`–`204`）：`x > y` 占 `a1`，`not` 占 `a2`：
>   ```text
>   200: if x > y goto 203
>   201: a1 = 0
>   202: goto 204
>   203: a1 = 1
>   204: a2 = not a1
>   ```

---

## 7. 折叠真题验收（Q3 四大高频真题英文高分答卷）

> [!example]- 真题 1：2025-01 Q3(a) (6 marks) & 2026-01 Q3(b) (5 marks) · 综合属性 vs 继承属性
> **原题**：
> > Explain the difference between a synthesised attribute and an inherited attribute.
>
> **英文满分答卷模板**：
> ```text
> A synthesised attribute at a node in a parse tree is computed from the attribute
> values of its children, so information flows bottom-up (from leaves to the root).
> Example: for E -> E1 + T, the semantic rule E.val = E1.val + T.val computes E.val
> from its children E1 and T; thus val is a synthesised attribute.
>
> An inherited attribute at a node is computed from the attribute values of its parent
> and/or its siblings, so information flows top-down or sideways (capturing context).
> Example: for a declaration D -> T L and L -> L1 , id, the rule L.in = T.type passes
> the declared type from sibling T to L, and L1.in = L.in passes it from parent L down
> to child L1; thus in is an inherited attribute.
>
> Key difference: a synthesised attribute depends only on the children of the node,
> whereas an inherited attribute depends on the parent and/or siblings (the context
> in which the node appears).
> ```
>
> 原主题页精讲：[[classnote/CS424/往年题/按主题/05-语法制导翻译与中间代码#2026|往年题 05 · 2026-01 Q3(b)]]

> [!example]- 真题 2：2025-01 Q3(c) (8 marks) & 2026-Autumn Q3(b) (8 marks) · 台式计算器注释语法树
> **原题**：
> > Table 1 shows the syntax-directed definition for a desk calculator program. For the expression: $3 * 5 + 4n$, show how the synthesised attribute $val$ gets computed with an annotated parse tree.
>
> **英文满分答卷模板**（卷面必须画出如第 3.2 节图 5.3 的完整注释语法树，并在旁边附下面文字说明）：
> ```text
> All attributes in Table 1 are synthesised (an S-attributed definition), so the
> annotated parse tree is evaluated bottom-up from the leaves to the root:
>
> 1. F.val = digit.lexval = 3                 (by F -> digit)
> 2. T.val = F.val = 3                        (by T -> F)
> 3. F.val = digit.lexval = 5                 (by F -> digit)
> 4. T.val = T1.val × F.val = 3 × 5 = 15      (by T -> T1 * F)
> 5. E.val = T.val = 15                       (by E -> T)
> 6. F.val = digit.lexval = 4                 (by F -> digit)
> 7. T.val = F.val = 4                        (by T -> F)
> 8. E.val = E1.val + T.val = 15 + 4 = 19     (by E -> E1 + T)
> 9. L -> E n executes print(E.val), which prints 19.
> ```
>
> 原主题页精讲：[[classnote/CS424/往年题/按主题/05-语法制导翻译与中间代码#2026|往年题 05 · 2026-Autumn Q3(b)]]

> [!example]- 真题 3：2025-Autumn Q3(a) (6 marks) & 2026-Autumn Q3(a) (6 marks) · 抽象语法树 AST
> **原题**：
> > What is an abstract syntax tree? Please give an example of an abstract syntax tree.
>
> **英文满分答卷模板**：
> ```text
> An abstract syntax tree (AST) is a condensed form of a parse tree in which each
> interior node represents an operator and the children of the node represent its
> operands.
> Unlike a parse tree (concrete syntax tree), which includes non-terminals (E, T, F...)
> and punctuation such as parentheses, the AST strips off non-terminals and syntactic
> punctuation, keeping only the essential operators and operands for semantic analysis
> and code generation.
>
> Example: the abstract syntax tree for the expression 9 - 5 + 2 is:
>
>         +
>        / \
>       -   2
>      / \
>     9   5
>
> Since '-' and '+' are left-associative, the root is '+'; its left child is the
> subtree for 9 - 5 and its right child is the operand 2 (evaluating to 6).
> ```
>
> 原主题页精讲：[[classnote/CS424/往年题/按主题/05-语法制导翻译与中间代码#2026|往年题 05 · 2026-Autumn Q3(a)]]

> [!example]- 真题 4：2026-01 Q3(a) (10 marks) · 布尔表达式三地址码（TAC）
> **原题**：
> > Use the table (See Table 1) of syntax-directed translation rules to show this statement can be translated into three-address code (TAC).
> > *(注：2026-01 原卷漏印了要翻译的语句，考场如遇类似情况务必先在答卷开头写明假设的语句，如课件 `sa.pdf p.20` & 课上例题 `not (a < b and c < d or e < f)`，再完整展开！)*
>
> **英文满分答卷模板**（卷面同时画出语法树并标注 `a1`–`a6`）：
> ```text
> Statement to translate: not (a < b and c < d or e < f)
>
> Using the numerical representation (1 = true, 0 = false), each node E receives a fresh
> temporary variable via E.place = newtemp:
>   a1: a < b      a2: c < d      a3: a1 and a2
>   a4: e < f      a5: a3 or a4   a6: not a5
>
> Each relational expression (id1 relop id2) emits 4 statements starting at address N:
>   N:   if id1 relop id2 goto N+3
>   N+1: E.place = 0
>   N+2: goto N+4
>   N+3: E.place = 1
> Each logical operation (and, or, not) emits 1 statement.
>
> Three-address code (starting at 100):
> 100: if a < b goto 103
> 101: a1 = 0
> 102: goto 104
> 103: a1 = 1
> 104: if c < d goto 107
> 105: a2 = 0
> 106: goto 108
> 107: a2 = 1
> 108: if e < f goto 111
> 109: a4 = 0
> 110: goto 112
> 111: a4 = 1
> 112: a3 = a1 and a2
> 113: a5 = a3 or a4
> 114: a6 = not a5
>
> The final truth value of the whole expression is stored in a6.
> ```
>
> 原主题页精讲：[[classnote/CS424/往年题/按主题/05-语法制导翻译与中间代码#2026|往年题 05 · 2026-01 Q3(a)]]
