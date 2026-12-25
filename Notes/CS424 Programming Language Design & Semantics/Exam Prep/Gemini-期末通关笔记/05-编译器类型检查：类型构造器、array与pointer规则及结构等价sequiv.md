---
cssclasses: [classnote]
tags: [CS424, 期末通关笔记]
---

# 05 · 编译器类型检查：类型构造器、array 与 pointer 规则及结构等价 `sequiv`

> **本篇定位**：直接锁定期末 **Q3 后半壁江山**——2025–2026 年 Wu 老师 4 场试卷里，**4/4 场一字不差必考** `E → E₁[E₂]` 和 `E → E₁↑` 两条类型检查规则（每次 10–11 分！），外加 2025-Autumn 考过 8 分的递归算法 `sequiv(s, t)`。内容独立、套路极其固定，是整张卷子里性价比最高、最容易拿满分的模块之一。
>
> **前置衔接**：上一篇 [[04-语法制导翻译：综合与继承属性、注释语法树、AST与三地址码|04 · 语法制导翻译]] 讲了“给语法树结点挂综合属性、从叶子往根自底向上算”。今天我们把这套方法直接套到新属性 `type` 上，就能造出一个真正的编译器类型检查器！
>
> **配套直达**：[[CS424-W6-2.布尔表达式的中间代码与类型检查入门|W6-2 正式笔记]] ｜ [[CS424-W7-1.函数类型与类型等价|W7-1 正式笔记]] ｜ [[classnote/CS424/往年题/按主题/06-类型检查|往年题 06 · 编译器类型检查]]

> [!abstract] 读完这一篇，你会彻底掌握这 4 件事
> 1. **类型检查器在干嘛**：为什么语法对了程序还会错，静态检查和动态检查的分工是什么。
> 2. **类型表达式与 5 种类型构造器**：如何把任意复杂变量/函数（数组、指针、积、记录、函数）写成标准类型表达式。
> 3. **4/4 场必考规则（满分核心）**：写出 `E → E₁[E₂]`、`E → E₁↑` 以及算术、函数调用、语句的完整类型检查规则，并会画带类型的检查树走查。
> 4. **名字等价 vs 结构等价 & 12 行 `sequiv(s, t)`**：分清两把等价尺子，闭着眼睛写出并手算追踪 `sequiv` 递归算法。

---

## 一、零基础入门：编译器里的“类型检查器”到底在干嘛？

### 1.1 语法对了，程序就能运行吗？

想象你在组装一台电脑。说明书的“语法规则”只要求：**线缆的一头插在主板上，另一头插在配件上**。

于是你把显卡电源线硬塞进了内存插槽里——从“线接配件”的形状看好像接上了，但通电瞬间就会烧毁。

写程序也是如此。下面三行代码在语法分析（Parsing）阶段完全合法，都能搭出漂亮的语法树：

- `x[1]`，但 `x` 是个普通整数，根本不是数组；
- `p↑`（对指针 `p` 解引用，取出它指向的东西），但 `p` 是个整数，不是指针；
- `a[p]`，下标 `p` 是个指针，不是整数。

语法分析器只管“句子的长相合不合文法”，不管“变量里装的是什么货”。真正充当**零件接口安检员**的，就是紧跟在语法分析器后面的**类型检查器（Type Checker）**。

```mermaid
flowchart LR
    A["记号流 (token stream)"] --> B["语法分析器 (parser)"]
    B --> C["语法树 (syntax tree)"]
    C --> D["类型检查器 (type checker)"]
    D --> E["语法树 (syntax tree，附类型 / type_error)"]
    E --> F["中间代码生成器 (intermediate code generator)"]
    F --> G["中间表示 (intermediate representation)"]
```

- **位置（`type_checking_1.pdf p.4` 原图）**：语法分析器之后、中间代码生成器之前。
- **输入**：语法树（具体语法树或 AST 均可）+ 符号表（记录每个变量声明时写好的类型）。
- **输出**：附带类型标注的同一棵语法树（`syntax tree`），如果某处接口对不上，就冒出特殊标记 `type_error`；随后交给中间代码生成器产出中间表示（`intermediate representation`，如三地址码）。
- **为什么要先检查再生成代码**：后面的代码生成器要知道 `+` 该翻译成整数加法指令还是浮点加法指令、取 `a[i]` 每个元素占几个字节。类型检查提前算好并拦住错误，后面就省事了。

> [!summary] 总结
> - **语法对 ≠ 类型对**：语法分析只看结构形状，类型检查器像安检员，负责核对运算两边的类型是否兼容。
> - **流水线位置**：在语法分析器之后、中间代码生成器之前；输入语法树，输出带类型的树或 `type_error`。

---

### 1.2 静态检查 vs 动态检查：编译时能查完一切吗？

“安检”可以在两个时间点做：

| 维度 | 静态检查（Static Checking） | 动态检查（Dynamic Checking） |
|---|---|---|
| **什么时候做** | **编译时**（程序还没跑） | **运行时**（程序边跑边查） |
| **谁来做** | 编译器 | 编译器偷偷插进目标代码里的检查指令 |
| **典型例子** | `p↑` 中 `p` 不是指针；`break` 写在循环外面 | **数组下标越界**（如 `Table[i]` 中 `i` 是否落在 `0..254`） |
| **优缺点** | 提前揪出错误、不拖慢运行；但偏保守 | 灵活；但每次运行都要查，拖慢速度 |

> [!note] 为什么数组下标越界不能静态查？（`type_checking_1.pdf p.12` 原例）
> 课件举的例子是 `char Table[] = new char[255];`，然后在代码里访问 `Table[i]`（`i` 是整数）。编译器只知道 `i` 是个整数，但程序运行前输入给 `i` 的可能是 `10`，也可能是 `999`。编译器一般没法在编译时保证运行时的 `i` 一定落在 `0..254` 之间，所以“下标是不是整数”能**静态查**，“下标有没有越界”只能**动态查**！

顺便记住：**静态检查不只查类型**，常见有四类（`type_checking_1.pdf p.3`）：
1. **类型检查（Type checks）**：运算符两边类型对不对得上（如不能把数组和函数相加）。
2. **控制流检查（Flow-of-control checks）**：跳转有没有合法落点（如 `break` 必须在循环或 `switch` 内）。
3. **唯一性检查（Uniqueness checks）**：不该重名的地方有没有重复（如**同一个类里同一标识符只能定义一次**、同一变量声明两次、`switch` 里 `case` 标号重复）。
4. **名字相关检查（Name-related checks）**：必须成对出现的名字是否一致（如 Ada 里 `loop` 或 `block` 的首尾名字必须一致）。

设计类型检查器需要三样信息（`type_checking_1.pdf p.5`）：语言的语法结构、类型的写法、给语法结构指派类型的规则（课件以 C 参考手册一元运算符 `&` 为例：操作数类型为 `T`，则 `&` 的结果为 `pointer(T)`）。两个常考小术语也一并记清：
- **类型系统（Type System）** = **类型表达式**（类型的写法） + **一组规则**（给程序各部分指派类型；课件 `p.11` 定义重点强调“一组指派类型表达式的规则”）。类型检查器就是把这套规则写成程序。
- **可靠的类型系统（Sound Type System）**：只要类型系统给程序各部分指派的都不是 `type_error`，程序运行起来就不会出现类型错误（从而可省掉动态类型检查，但数组越界仍需动态查）。**强类型**（Strongly Typed）语言就是编译器能保证所接受的程序运行时不出类型错误。

> [!summary] 总结
> - **静态检查 = 编译时查**（类型、控制流、唯一性、名字相关四类）；**动态检查 = 运行时查**（最经典例子：数组下标越界）。
> - **类型系统 = 类型表达式 + 指派类型的规则**；类型检查器就是这套规则的实现。

---

## 二、类型表达式与 5 种类型构造器

### 2.1 类型怎么写进符号表？——类型表达式（Type Expressions）

`integer` 很容易存进符号表。但如果程序里声明了一个复杂变量，比如“指向‘元素是字符的数组’的指针”，或者“吃两个字符、吐出一个整数指针的函数”，总不能写一长段大白话存进表里吧？

编译器用一套标准化公式来书写任何类型，叫**类型表达式（Type Expression）**。它由三部分递归搭成：

1. **基本类型（Basic Types）**：不可再拆的原子零件。

| 基本类型 | 含义 | 备注 |
|---|---|---|
| `boolean` | 布尔值（真 / 假） | 条件判断专用 |
| `char` | 单个字符 | 字符常量 `literal` 的类型 |
| `integer` | 整数 | 整数常量 `num` 的类型 |
| `real` | 实数（浮点数） | `tc1` 与 `tc2 p.6`（`root`）写 `real`；`tc2 p.13` 位编码及后续类型转换/推断写 `float`，均指浮点类型 |
| `void` | 空类型（“没有值”） | 专门给**语句**（赋值、`if`、`while`）用 |
| `type_error` | 类型出错标记 | 检查失败时返回的特殊类型 |

> [!tip] 为什么 `void` 和 `type_error` 也算基本类型？
> 它们内部没有子结构。有了这两个特殊记号，编译器对一切表达式和语句都可以统一写成“算出某个合法类型，否则算出 `type_error`”，不需要另写异常机制！

2. **类型名（Type Names）**：给某个类型起的外号，例如 `type row = record ... end` 里的 `row`。
3. **类型构造器（Type Constructors）**：把已有类型组装成更复杂类型的“乐高积木”。

> [!summary] 总结
> - **类型表达式**就是类型的标准写法，递归定义为：**基本类型**、**类型名**、或**类型构造器套在类型表达式上**。
> - 6 个基本类型：`boolean`、`char`、`integer`、`real`（`float`），外加两个特殊基本类型 `void`（无值）和 `type_error`（报错）。

---

### 2.2 五种类型构造器逐个拆解（必背！）

下面五个构造器是龙书第 6 章和 Wu 老师课堂的全家桶，其中 **4 个（`array`、`product`、`pointer`、`function`）在 2025-Autumn Q3(b) 直接点名考过**！

#### ① 数组构造器：`array(S, T)`（课件 `tc1 p.6` 与龙书写 `array(I, T)`，`tc1 p.17` 规则写小写 `array(s, t)`）
- **含义**：下标集（index set）为 `S`、元素类型为 `T` 的数组。
- **例子**：
  - 课件 `tc1 p.6` 原例：`int A[] = new int[10];` → **`array(1..10, integer)`**（注：课件为与简单语言“数组从 1 开始”的约定一致而写成 `1..10`；真实 Java 数组以及 `tc1 p.12` 的 `Table` 例子是从 `0` 数起）
  - 龙书 Pascal 原例：`var A: array [1..10] of integer;` → **`array(1..10, integer)`**
- **⚠️ 注意**：下标集 `S` 是类型表达式的一部分！`array(1..10, integer)` 和 `array(1..20, integer)` 在这套体系里是**不同类型**！另外，Wu 老师 4 场原题一律写 **`array(S, T)`**，课件定义与龙书写 `array(I, T)`，课件规则写 `array(s, t)`，第一个位置全指下标集——**考试一定跟着题面写 `S`！**

#### ② 指针构造器：`pointer(T)`
- **含义**：指向类型为 `T` 的对象的指针（"pointer to an object of type $T$"）。
- **例子**：
  - Pascal：`var p: ↑ integer;`（这里的 `↑` 是声明指针的符号）→ **`pointer(integer)`**
  - C 风格：`int *p;` → **`pointer(integer)`**
  - 指向数组的指针：`pointer(array(1..10, integer))`；元素是指针的数组：`array(1..10, pointer(integer))`——看清谁套在外面！

#### ③ 笛卡尔积构造器：`T₁ × T₂`（2025-Autumn 题面写 `product(T₁, T₂)`）
- **含义**：一对有序值，第一个是 `T₁` 类型，第二个是 `T₂` 类型。
- **结合性**：`×` **左结合**，所以 `T₁ × T₂ × T₃` 表示 `(T₁ × T₂) × T₃`。
- **用途**：最常见用来打包**多参数函数的参数列表**！比如两个整数参数 `(int, int)` 打包成一个积类型 `integer × integer`。

#### ④ 函数构造器：`D → R`（2025-Autumn 题面写 `function(D, R)`）
- **含义**：把定义域（domain）类型 `D` 映射到值域（range）类型 `R` 的函数。
- **优先级与结合性**：
  - **`×` 的优先级高于 `→`**，所以 `char × char → pointer(integer)` 读作 `(char × char) → pointer(integer)`（吃一对 `char`，吐一个整数指针）。
  - **`→` 右结合**，所以 `integer → integer → integer` 读作 `integer → (integer → integer)`。
- **例子（对齐 `tc1 p.9` 与 `tc2 p.6` 课件原例）**：
  - 课件 `fun`（与取余运算 `mod` 同型）：**`int × int → int`**（或 **`integer × integer → integer`**，课件两种写法混用）
  - 课件 `fun1`（龙书 `function f(a, b: char): ↑ integer;`）：**`char × char → pointer(integer)`**
  - 龙书高阶函数 `g`：**`(integer → integer) → (integer → integer)`**（吃一个函数、返回一个函数）
  - 课件 `tc2 p.6` 高阶函数 **`root : (real → real) × real → real`**（即 `((real → real) × real) → real`，Pascal 声明 `function root (function f (real): real; x: real): real;`）：吃一个“实数到实数函数”和一个实数，吐一个实数。

#### ⑤ 记录构造器：`record(...)`（补充了解）
- **含义**：**字段有名字的笛卡尔积**（就像 C 的 `struct`）。
- **例子**：
  ```text
  type row = record
      address: integer;
      lexeme: array [1..15] of char
  end;
  ```
  类型表达式为：`record((address × integer) × (lexeme × array(1..15, char)))`。

#### 类型表达式的树与 DAG（有向无环图）
编译器在内存里怎样存一条类型表达式？画成一棵**树**（内部结点是构造器，叶子是基本类型），或者把重复出现的相同结点合并共用，变成 **DAG（Directed Acyclic Graph，有向无环图）**，更省内存！

例如 `char × char → pointer(integer)` 的树和 DAG 对比：

```mermaid
flowchart TB
    subgraph Tree["树表示（两个 char 各占一格）"]
        f1["→"] --> p1["×"]
        f1 --> q1["pointer"]
        p1 --> c1["char"]
        p1 --> c2["char"]
        q1 --> i1["integer"]
    end
    subgraph DAG["DAG 表示（共用同一个 char）"]
        f2["→"] --> p2["×"]
        f2 --> q2["pointer"]
        p2 -->|"左、右两条边指向同一结点"| c3["char"]
        q2 --> i2["integer"]
    end
```

> [!summary] 总结
> - **四大核心构造器（考题原名对照）**：
>   - 数组：`array(S, T)`（下标集 `S`，元素类型 `T`）
>   - 指针：`pointer(T)`（指向 `T`）
>   - 积：`T₁ × T₂` / `product(T₁, T₂)`（一对值，左结合）
>   - 函数：`D → R` / `function(D, R)`（定义域 `D` 到值域 `R`，`×` 优先于 `→`，`→` 右结合）
> - **第五个构造器**：`record(...)` 是字段有名字的积。
> - **存储结构**：内部结点是构造器，叶子是基本类型；共用重复结点就是 DAG。

---

## 三、类型检查规则详解（4/4 场必考满分核心！）

### 3.1 统一模板：一条产生式，一条语义规则

回忆上一篇的 SDD（语法制导定义）：语法树里每个结点对应一条产生式，给非终结符 `E`（表达式）和 `S`（语句）挂一个**综合属性（Synthesised Attribute）`type`**。检查的过程就是**后序遍历语法树**——先算好所有孩子的 `.type`，再往上算出父亲的 `.type`。

几乎所有类型检查规则都长成同一个万能骨架：

```text
父.type = if <孩子的类型满足接口要求>
          then <算出的结果类型>
          else type_error
```

只要任何一个孩子不达标（或者孩子本身已经是 `type_error`），`if` 条件必定失败，立刻落入 `else` 分支返回 `type_error`。这样错误绝不会被“洗白”，而是像滚雪球一样**一路吸收并向上传递到整棵树的根**！

> [!summary] 总结
> - `E.type` 和 `S.type` 都是**综合属性**，自底向上后序遍历计算。
> - 万能模板：`if <条件全满足> then <结果类型> else type_error`。
> - **`type_error` 具有吸收性**：孩子出错，父亲一定跟着变成 `type_error`，一路传到根。

---

### 3.2 4/4 场一字不差必考题：`E → E₁[E₂]` 与 `E → E₁↑`

先看 Wu 老师连续四场期末考（2025-01、2025-Autumn、2026-01、2026-Autumn）几乎逐字复制粘贴的 10–11 分题面：
- 给出 `array(S, T)` 和 `pointer(T)`；
- 要求设计 `E → E₁[E₂]`（数组下标表达式）和 `E → E₁↑`（指针解引用表达式）的类型检查规则，每个 `E` 有综合属性 `type`。

#### 规则 1：数组下标 `E → E₁[E₂]`

想像写下 `A[i]`（即 `E₁` 是 `A`，`E₂` 是 `i`），安检员必须盘问三件事：
1. **方括号里的下标 `E₂` 合法吗？** 下标必须是整数 → **`E₂.type == integer`**。
2. **被取下标的 `E₁` 是不是数组？** 它的类型必须长成 `array(S, T)` 的样子 → **`E₁.type == array(S, T)`**。
3. **取出来的结果 `E` 是什么类型？** `A[i]` 拿出的是数组里的**一个元素**，不是整个数组！所以结果是 **`T`**（元素类型）！

合起来就是龙书第 1 版 p.350 & Wu 老师课堂标准规则：

```text
E → E₁[E₂]   { E.type = if E₂.type == integer and E₁.type == array(S, T)
                        then T
                        else type_error }
```

> [!warning] 两个最容易卡壳的问题（彻底搞懂绝不丢分！）
> 1. **为什么这里写 `E₂.type == integer`，而不是 `E₂.type == S`？**
>    因为在这套龙书类型系统里，`S` 是**下标集**（例如 `1..10` 这个范围），不是一个基本类型名！编译时的静态检查只核对“下标 `E₂` 是不是一个 `integer`”；至于运行时 `E₂` 的值到底有没有超出 `1..10`，编译器算不出来，要交给运行时做**动态越界检查**。所以 `S` 只在模式匹配里起到“确认 `E₁` 确实是个数组”的作用，不直接和 `E₂.type` 比较，也不参与结果类型！（龙书原文也特意写了 *"The index set $S$ is not used."*）
> 2. **`E₁.type == array(S, T)` 里的 `S` 和 `T` 是提前定义好的变量吗？**
>    不是！这是**模式匹配**（Pattern Matching）的写法。意思是：把 `E₁.type` 拆开看，如果它外层是 `array(...)`，就顺手把括号里第一项临时叫作 `S`、第二项临时叫作 `T`，然后返回 `T`。如果 `E₁.type` 是 `integer` 或 `pointer(integer)`，拆不开，直接走 `else` 返回 `type_error`！

#### 规则 2：指针解引用 `E → E₁↑`

想象写下 `p↑`（在 C 语言里就是 `*p`，意思是顺着指针 `p` 摸到它指向的那个盒子），安检员盘问两件事：
1. **`E₁` 是不是指针？** 它的类型必须能拆成 `pointer(T)` → **`E₁.type == pointer(T)`**。
2. **解引用拿出来的东西是什么类型？** 就是指针指向对象的类型 **`T`**！

标准规则：

```text
E → E₁↑      { E.type = if E₁.type == pointer(T)
                        then T
                        else type_error }
```

#### 拿 6 个小表达式立刻试刀！

假设符号表里有：`A : array(1..10, integer)`，`p : pointer(integer)`，`q : array(1..5, pointer(char))`，`x : integer`。

| 表达式 | 套哪条规则 | 子表达式类型 | 结果类型 | 原因 |
|---|---|---|---|---|
| `A[3]` | 数组下标 | `A : array(1..10, integer)`，`3 : integer` | **`integer`** | 拆出 `S = 1..10, T = integer`，返回 `T` |
| `x[1]` | 数组下标 | `x : integer`，`1 : integer` | **`type_error`** | `x` 不是 `array(S, T)` |
| `A[p]` | 数组下标 | `A : array(...)`，`p : pointer(integer)` | **`type_error`** | 下标 `p` 不是 `integer` |
| `p↑` | 指针解引用 | `p : pointer(integer)` | **`integer`** | 拆出 `T = integer`，返回 `T` |
| `p↑↑` | 指针解引用 | 内层 `p↑ : integer` | **`type_error`** | 对 `integer` 再次 `↑`，拆不出 `pointer(T)` |
| `q[2]↑` | 先数组再指针 | `q[2] : pointer(char)` → 再解引用 | **`char`** | 先剥 `array` 得 `pointer(char)`，再剥 `pointer` 得 `char` |

> [!summary] 总结
> - **数组下标 `E → E₁[E₂]`**：`if E₂.type == integer and E₁.type == array(S, T) then T else type_error`（记住结果是元素类型 `T`，不是 `array(S, T)`，下标检查 `integer`！）。
> - **指针解引用 `E → E₁↑`**：`if E₁.type == pointer(T) then T else type_error`。
> - 两条规则都靠**模式匹配**把 `T` 从 `E₁.type` 里剥出来。

---

### 3.3 补全整套龙书类型检查规则（声明 + 叶子 + 运算 + 函数调用 + 语句）

为了让知识成体系、能独立走完一整段代码，把同一套龙书语言里的其余规则一张表收全：

#### (1) 声明规则：把类型写进符号表（`tc1 p.13–14` 简单语言示例：`key : integer; key mod 1999`）

| 产生式 | 语义规则 | 白话解释 |
|---|---|---|
| `D → id : T` | `addType(id.entry, T.type)` | 把算好的类型写进标识符 `id` 的符号表入口（`tc1` 写 `addType`，`sa.pdf`/龙书写 `addtype`，同一函数） |
| `T → char` | `T.type = char` | 基本类型 |
| `T → integer` | `T.type = integer` | 基本类型 |
| `T → array [ num ] of T₁` | `T.type = array(1..num.val, T₁.type)` | 数组声明，该简单语言约定下标从 1 到 `num.val` |
| `T → ↑ T₁` | `T.type = pointer(T₁.type)` | 指针类型声明 |
| `T → T₁ "→" T₂` | `T.type = T₁.type → T₂.type` | 函数类型声明（引号里的 `→` 是类型构造器，`tc2 p.3`） |

#### (2) 表达式规则：自底向上算 `E.type`

| 产生式 | 语义规则 | 白话解释 |
|---|---|---|
| `E → literal` | `E.type = char` | 字符常量直接给 `char` |
| `E → num` | `E.type = integer` | 整数常量直接给 `integer` |
| `E → num . num` | `E.type = float` | 带小数点的浮点常量给 `float`（`tc2 p.23–24`） |
| `E → id` | `E.type = lookup(id.entry)` | 变量查符号表拿类型 |
| `E → E₁ mod E₂` | `E.type = if E₁.type == integer and E₂.type == integer then integer else type_error` | 取余要求两边都是整数（如 `key mod 1999`） |
| `E → E₁ op E₂`（`tc2 p.23–24` 算术与转换规则） | `if E₁.type == integer && E₂.type == integer then integer elseif` 其余三种 `integer`/`float` 组合 `then float else type_error` | 任意算术运算符 `op`：整配整得 `integer`，见 `float` 自动隐式升格为 `float`，其余 `type_error` |
| `E → E₁[E₂]` | `E.type = if E₂.type == integer and E₁.type == array(S, T) then T else type_error` | **必考！** 数组取元素 |
| `E → E₁↑` | `E.type = if E₁.type == pointer(T) then T else type_error` | **必考！** 指针解引用 |
| `E → E₁ ( E₂ )` | `E.type = if E₂.type == s and E₁.type == s → t then t else type_error` | 函数调用：实参匹配定义域 `s`，结果为值域 `t` |

> [!note] 补充：`tc2 p.20–24` 类型转换（Type Conversion）三要点
> - **后缀式插指令**：整数与浮点在硬件里表示不同、不能直接相加；对 `x + i`（`x: float, i: integer`），编译器生成后缀式 **`x i inttofloat float+`**（龙书写 `inttoreal`/`real+`），先转 `i` 再做浮点加。
> - **隐式 vs 显式**：**隐式转换**（coercion）由编译器自动插入（原则上只往不丢信息的方向转，如 `integer → float`；常量转换在编译时直接完成）；**显式转换**由程序员手写，类型检查器像函数调用一样检查是否合法。
> - **工程实现提醒**：课上强调真实编译器不会直接写一大串 `if-elseif`（不好扩展），而是用数据结构存类型信息并用循环检查操作数。

> [!tip] 多参数函数怎么套 `E → E₁ ( E₂ )`？
> 不用新增产生式！如果有 $n$ 个参数，逗号表达式把它们打包成一个笛卡尔积 `T₁ × T₂ × ... × Tₙ`，整个积就是 `E₂.type`，直接去和函数定义域 `s` 比对！例如 `f : char × char → pointer(integer)`，调用 `f('a', 'b')` 时 `E₂.type = char × char`，匹配 `s`，结果是 `pointer(integer)`。

#### (3) 语句规则：语句没有值，合法一律返回 `void`

| 产生式 | 语义规则 | 关键细节 |
|---|---|---|
| `S → id = E` | `S.type = if id.type == E.type then void else type_error` | `==` 课上强调可按“类型相容”理解（如子类可赋给父类） |
| `S → if E then S₁` | `S.type = if E.type == boolean then S₁.type else type_error` | **⚠️ 结果写 `S₁.type` 不写 `void`！** 否则会吞掉 `S₁` 内部的 `type_error`！ |
| `S → while E do S₁` | `S.type = if E.type == boolean then S₁.type else type_error` | 同上，条件必须 `boolean`，结果取 `S₁.type` |
| `S → S₁ ; S₂` | `S.type = if S₁.type == void and S₂.type == void then void else type_error` | 顺序执行：一条错，整段变成 `type_error` |

> [!note] 赋值规则的推广与 `type_error` 细节
> 1. 赋值左端不仅限于单个 `id`，推广到任意左值 `L`（如数组元素 `a[i]`、指针解引用 `p↑`）即 `S → L = E`：要求 `L.type` 与 `E.type` 匹配且**均不为 `type_error`**，此时 `S.type = void`，否则为 `type_error`。
> 2. 切记 `type_error` 永不算与 `type_error` 匹配——如果赋值左右两边同时出错，整条赋值语句的结果仍然是 `type_error`，绝不会“负负得正”变成 `void`！

> [!summary] 总结
> - **声明写表（`addtype`），叶子查表（`lookup`）**。
> - **函数调用 `E₁(E₂)`**：`E₁` 是 `s → t` 且 `E₂` 是 `s` 才得 `t`；多参数自动打包成积。
> - **语句无值给 `void`**：`if` / `while` 条件必须 `boolean`，且返回 `S₁.type` 保证体内的错误能上传。

---

### 3.4 完整走查：画一棵带类型标注的检查树

**例题**：已知符号表中有声明：
- `a : array(1..10, pointer(integer))`（元素是整数指针的数组）
- `i : integer`
- `f : integer → boolean`

请用语法树自底向上检查以下两个表达式的类型：
1. **合法版**：`f(a[i]↑)`
2. **出错版**：`f(a[i])`（漏写了解引用符号 `↑`）

#### ① 合法版：`f(a[i]↑)` 的带类型检查树

```mermaid
flowchart TB
    root["E: f(a[i]↑) ｜ type = boolean"] --> fnode["E₁: f ｜ type = integer → boolean"]
    root --> deref["E₂: a[i]↑ ｜ type = integer"]
    deref --> arr["E: a[i] ｜ type = pointer(integer)"]
    arr --> anode["E₁: a ｜ type = array(1..10, pointer(integer))"]
    arr --> inode["E₂: i ｜ type = integer"]
```

**自底向上 6 步走查**：
1. 叶子 `a` 查表 → `array(1..10, pointer(integer))`。
2. 叶子 `i` 查表 → `integer`。
3. 数组下标 `a[i]`：下标 `i` 是 `integer`，`a` 匹配 `array(S, T)` 得 `T = pointer(integer)` → 结果 **`pointer(integer)`**。
4. 指针解引用 `a[i]↑`：内层匹配 `pointer(T)` 得 `T = integer` → 结果 **`integer`**。
5. 叶子 `f` 查表 → `integer → boolean`。
6. 函数调用 `f(a[i]↑)`：`f` 拆出 `s = integer, t = boolean`，实参 `a[i]↑` 类型正好是 `integer == s` → 根节点类型 **`boolean`**（检查通过！）。

#### ② 出错版：`f(a[i])`（漏了 `↑`）发生了什么？
- 第 3 步算完 `a[i]` 的类型是 `pointer(integer)`。
- 直接进入函数调用 `f(a[i])`：`f` 要求实参类型 `s = integer`，可传进去的 `E₂.type = pointer(integer)`，两者不等！
- 于是根节点立刻变成 **`type_error`**，类型检查器成功在编译阶段抓到了“忘了对指针解引用”的 Bug！

> [!summary] 总结
> - 画带类型检查树一律**从叶子往上推**：先查表定叶子，再逐层套下标、解引用、函数调用规则。
> - 复杂嵌套表达式（如 `a[i]↑`）本质就是一层层剥洋葱：先剥外层 `array`，再剥里层 `pointer`。

---

## 四、名字等价 vs 结构等价 & 递归算法 `sequiv(s, t)`

### 4.1 两种“相等”：看身份证，还是剥外衣看骨头？

前面所有规则里都写着 `==`，比如 `E₂.type == s`、`id.type == E.type`。但两个复杂类型表达式，到底怎样才算“相等”？

先看一段 Pascal 声明：

```pascal
type link = ↑ cell;
var  next : link;
     last : link;
     p    : ↑ cell;
     q, r : ↑ cell;
```

现在问：`next`（类型写成 `link`）和 `p`（类型写成 `pointer(cell)`）是同一个类型吗？编译器世界里有**两把不同的尺子**：

| 对比项 | 名字等价（Name Equivalence） | 结构等价（Structural Equivalence） |
|---|---|---|
| **生活类比** | **查身份证名字**：名字必须一字不差，绝不拆开看里面 | **做 X 光透视**：把名字外衣全剥掉，看内部骨头结构是不是一模一样 |
| **对待类型名** | 每个类型名都是独立的新类型，**不展开** | 把类型名**展开**成定义它的类型表达式后再比 |
| **`next` vs `last`** | 同型（都叫 `link`） | 同型（展开都是 `pointer(cell)`） |
| **`p` vs `q, r`** | 同型（都写成 `pointer(cell)`） | 同型 |
| **`next` vs `p`** | **不同型！**（`link` ≠ `pointer(cell)`） | **同型！**（展开后一模一样） |

**结构等价的严格定义**（龙书 p.353，背诵这句英文答题可直接加分！）：
> Two type expressions are **structurally equivalent** if they are either:
> 1. the **same basic type**, or
> 2. formed by applying the **same constructor** to **structurally equivalent types**.

一句话翻译：**要么是同一个基本类型，要么外层套着同一种构造器、且里头对应的每一块也递归地结构等价！**

> [!note] 延伸知识（W7-1 课堂补充，概念题防身）
> 1. **递归类型会成环**：链表 `type link = ↑ cell; cell = record info: integer; next: link end;` 如果彻底把名字 `cell` 展开，指针的箭头会指回 `record` 根节点，形成**环（cycle）**。普通 `sequiv` 不查环，遇到有环图会死循环！**C 语言躲开环的办法**是：采用无环表示，把 `struct` 的名字留在叶子上不展开，而且“先声明后使用”唯一的例外就是“指向未声明 `struct` 的指针”。因此 C 除了 `struct`（按名字等价）之外，都用结构等价。
> 2. **位编码加速（Ritchie C 编译器，`tc2 p.13–16`）**：每次比结构等价都要递归遍历图，太慢。可以把基本类型编成最右 4 位（`tc2 p.13` 原表 5 种：`boolean = 0000`, `char = 0001`, `integer = 0010`, `float = 0011`, `double = 0100`），往左每 2 位压一层构造器（`pointer = 01`, `array = 10`, `freturns = 11`），最里层紧挨基本类型，例如 `array(pointer(freturns(char))) = 100111 0001`（整数 `625`）。比类型时分两步：**先比整数**，整数不同就**一定不等价**（一步秒杀）；**整数相同再跑 `sequiv` 确认**（因为数组长度和函数参数没进位串，`array(1..10, integer)` 和 `array(1..20, integer)` 位串同为 `000010 0010` 但实际不等价）。

> [!summary] 总结
> - **名字等价不展开名字**（`link` ≠ `pointer(cell)`）；**结构等价展开名字看长相**（`link` = `pointer(cell)`）。
> - **结构等价两条定义**：同一基本类型；或同一构造器套在结构等价的子类型上。
> - **递归类型展开成环**，普通 `sequiv` 只能用在无环类型图（树/DAG）上。

---

### 4.2 逐行拆解 `sequiv(s, t)`（12 行核心算法！）

既然结构等价的定义是递归的，判定算法 `sequiv(s, t)` 也天然是一个递归函数——输入两个类型表达式 `s` 和 `t`，返回布尔值 `true` 或 `false`。

> [!important] 考试记号提醒！
> 龙书原版把积写成 `s₁ × s₂`、函数写成 `s₁ → s₂`（课件 `tc2 p.11` 伪代码头写 `sequiv(s, t)` 且模式比对写 `==` 如 `s == array(s₁, s₂)`，与龙书 `=` 完全等价）；但 **2025-Autumn Q3(b) 题面明确指定只能用四种函数风格构造器名**：`array(S, T)`、`product(T₁, T₂)`、`function(D, R)`、`pointer(T)`！下面给出按题面记号写的标准满分版，括号里标注对应的龙书记号：

```text
(1)  function sequiv(s, t): boolean;
     begin
(2)      if s and t are the same basic type then
(3)          return true
(4)      else if s = array(S₁, S₂) and t = array(T₁, T₂) then
(5)          return sequiv(S₁, T₁) and sequiv(S₂, T₂)
(6)      else if s = product(S₁, S₂) and t = product(T₁, T₂) then     // 龙书写 s₁ × s₂
(7)          return sequiv(S₁, T₁) and sequiv(S₂, T₂)
(8)      else if s = pointer(S₁) and t = pointer(T₁) then
(9)          return sequiv(S₁, T₁)
(10)     else if s = function(S₁, S₂) and t = function(T₁, T₂) then   // 龙书写 s₁ → s₂
(11)         return sequiv(S₁, T₁) and sequiv(S₂, T₂)
         else
(12)         return false
     end
```

**6 个分支逐行解剖**：
- **分支 1（第 2–3 行 · 递归出口）**：如果 `s` 和 `t` 是同一个基本类型（例如 `integer` 对 `integer`，或者同样的下标集 `1..10` 对 `1..10`），直接返回 `true`！**绝不能漏这行，否则所有调用最后都会掉进 `else` 返回 `false`！**
- **分支 2（第 4–5 行 · 数组）**：`s = array(S₁, S₂)` 不是赋值，是模式匹配“把数组拆成下标集 `S₁` 和元素类型 `S₂`”。**两半都要递归比**（`sequiv(S₁, T₁) and sequiv(S₂, T₂)`）！如果漏比下标集，会把 `array(1..10, integer)` 和 `array(1..20, integer)` 误判成等价！
- **分支 3（第 6–7 行 · 积）**：左半对左半、右半对右半，两半都等价才 `true`。
- **分支 4（第 8–9 行 · 指针）**：指针构造器只有一个子成分，**只递归调用一次** `sequiv(S₁, T₁)`。
- **分支 5（第 10–11 行 · 函数）**：定义域对定义域、值域对值域，两半都等价才 `true`。
- **分支 6（第 12 行 · 兜底）**：只要最外层形状对不上（比如一个是 `pointer` 一个是 `integer`，或者一个是 `integer` 一个是 `real`），一律返回 `false`，里面看都不用看！

> [!summary] 总结
> - **`sequiv(s, t)` 口诀：“1 个出口 + 4 个构造器 + 1 个兜底 false”**。
> - 只有 `pointer` 拆出 1 半，其余 `array` / `product` / `function` 都是拆出 2 半并 `and` 起来。
> - **数组必须两半都比**（下标集 + 元素类型），写代码时构造器名严格照题面！

---

### 4.3 手把手走查：多层嵌套指针数组的递归调用树

光背代码不够，我们拿一对多层嵌套的类型走到底，看清每次递归是怎么一层层剥开、再怎么把 `true`/`false` 往回传的！

**待比较的两个类型**：
- `s = pointer(array(1..10, product(integer, real)))`
- `t = pointer(array(1..10, product(integer, boolean)))`

白话直觉：两边外层都是指针，都指向下标 `1..10` 的数组，数组元素都是“一对值”，第一个都是 `integer`，但第二个一个是 `real` 一个是 `boolean`——所以整体应该是 **`false`**。

**递归调用树**：

```mermaid
flowchart TB
    c1["① pointer(...) vs pointer(...) ｜ 分支4 → false"] --> c2["② array(1..10, ...) vs array(1..10, ...) ｜ 分支2 → true and false = false"]
    c2 --> c3["③ 1..10 vs 1..10 ｜ 分支1 → true"]
    c2 --> c4["④ product(integer, real) vs product(integer, boolean) ｜ 分支3 → true and false = false"]
    c4 --> c5["⑤ integer vs integer ｜ 分支1 → true"]
    c4 --> c6["⑥ real vs boolean ｜ 分支6(else) → false"]
```

**逐行追踪表**：

| 序号 | 本次调用 `sequiv(s, t)` | 命中哪个分支 | 子调用合并 | 返回值 |
|---|---|---|---|---|
| ① | `pointer(array(1..10, product(integer, real)))` vs `pointer(array(1..10, product(integer, boolean)))` | `pointer`（第 8–9 行） | 等 ② | **`false`** |
| ② | `array(1..10, product(integer, real))` vs `array(1..10, product(integer, boolean))` | `array`（第 4–5 行） | ③ `and` ④ = `true and false` | **`false`** |
| ③ | `1..10` vs `1..10` | 同基本类型（第 2–3 行） | 出口 | **`true`** |
| ④ | `product(integer, real)` vs `product(integer, boolean)` | `product`（第 6–7 行） | ⑤ `and` ⑥ = `true and false` | **`false`** |
| ⑤ | `integer` vs `integer` | 同基本类型（第 2–3 行） | 出口 | **`true`** |
| ⑥ | `real` vs `boolean` | 第 2–11 行全不中 → `else`（第 12 行） | 出口 | **`false`** |

再看一个“提前截断”的反例：比较 `array(1..10, pointer(integer))` 和 `array(1..20, pointer(integer))`。
- 第 1 次进入 `array` 分支，先比下标集 `sequiv(1..10, 1..20)` → 走 `else` 返回 **`false`**！
- 如果 `and` 采用短路求值，后面 `pointer(integer)` 根本不用再比，直接返回 `false`！

> [!summary] 总结
> - 追踪 `sequiv` 就是沿着两个类型表达式的树**同步往下剥**。
> - 只要有一片叶子落进 `else` 返回 `false`，经过一路 `and` 合并，根节点最终就是 `false`。

---

## 五、考前速查卡与自测检验

### 5.1 一页速查卡

| 考点 | 考前一眼记住 |
|---|---|
| **基本类型（6 个）** | `boolean`, `char`, `integer`, `real` (`float`), `void`, `type_error` |
| **5 个构造器** | `array(S, T)`、`pointer(T)`、`T₁ × T₂`（`product`）、`D → R`（`function`）、`record(...)` |
| **优先级与结合性** | `×` 左结合且优先于 `→`；`→` 右结合 |
| **数组下标规则（4/4 必考）** | `E → E₁[E₂]`：`E.type = if E₂.type == integer and E₁.type == array(S, T) then T else type_error` |
| **指针解引用规则（4/4 必考）** | `E → E₁↑`：`E.type = if E₁.type == pointer(T) then T else type_error` |
| **函数调用规则** | `E → E₁(E₂)`：`E.type = if E₂.type == s and E₁.type == s → t then t else type_error` |
| **语句规则** | 赋值合法给 `void`；`if`/`while` 条件须 `boolean` 且结果取 `S₁.type`；顺序须两条都 `void` |
| **名字等价 vs 结构等价** | 名字等价不展开名字；结构等价展开名字后比长相 |
| **`sequiv(s, t)` 骨架** | 同基本类型 → `true`；`array`/`product`/`function` 各比两半 `and`；`pointer` 比一半；`else` → `false` |

### 5.2 折叠自测题（先想再点开！）

> [!question]- 自测 1：写复杂类型表达式
> 写出以下声明的类型表达式：
> 1. `var M: array [1..5] of array [1..10] of char;`
> 2. `var fp: ↑ (integer × real → boolean);`
>
> **参考答案**：
> 1. `array(1..5, array(1..10, char))`（二维数组就是“元素是数组的数组”！）
> 2. `pointer(integer × real → boolean)`（因为 `×` 优先于 `→`，括号里的函数吃一个整数和一个实数，返回布尔值，外层再套一个 `pointer`。）

> [!question]- 自测 2：排查一段代码的 `type_error` 源头
> 已知符号表：`a : array(1..10, integer)`，`p : pointer(integer)`，`i : integer`。
> 求语句 `if i then a[p] = p↑` 中，哪几处出错？如果改成 `if i < 5 then a[p↑] = i`，整条语句的类型是什么？
>
> **参考答案**：
> - 原语句有两处错：① `if` 的条件 `i` 是 `integer` 而非 `boolean`；② `a[p]` 里下标 `p` 是 `pointer(integer)` 而非 `integer`，导致 `a[p]` 是 `type_error`，进而赋值语句是 `type_error`。
> - 改后：`i < 5` 是 `boolean`；`p↑` 解引用得 `integer`，恰好可以当 `a[...]` 的下标！所以 `a[p↑]` 得 `integer`，右边 `i` 是 `integer`，赋值语句得 `void`，`if` 取 `S₁.type = void`。整条语句类型是 **`void`**（完全合法！）。

> [!question]- 自测 3：`sequiv` 找错与辨析
> 1. 如果把 `sequiv` 的 `array` 分支错写成 `return sequiv(S₂, T₂)`（只比元素类型），举出一对会被误判的反例。
> 2. 设 `type t1 = pointer(integer); type t2 = pointer(integer); var x: t1; var y: t2;`。在名字等价和结构等价下，`x` 和 `y` 是否同型？
>
> **参考答案**：
> 1. 反例：`array(1..10, integer)` 和 `array(1..20, integer)`。它们下标范围不同、本应不等价，漏比 `S₁, T₁` 会误返回 `true`。
> 2. **名字等价**：不同型（`t1` 和 `t2` 名字不同，不展开）；**结构等价**：同型（展开后都是 `pointer(integer)`）。

---

## 六、期末真题实战验收（含可照抄英文答卷！）

原题全套汇编见：[[classnote/CS424/往年题/按主题/06-类型检查|往年题 · 06 类型检查]]。

> [!example]- 真题验收 1（4/4 场一字不差必考！2026-Autumn Q3(c) · 11 分 / 2026-01 Q3(c) · 10 分 / 2025-Autumn Q3(c) · 11 分 / 2025-01 Q3(b) · 11 分）
> **原题**：
> Given the following type constructors `array(S, T)` and `pointer(T)`:
> - `array(S, T)`: the type of an array with elements of type `T` and index set `S`.
> - `pointer(T)`: the type "pointer to an object of type `T`".
>
> Use them to design type checking rules for the following expressions. Note that each non-terminal `E` has a synthesised attribute `type`.
> - array expression: $E \to E_1[E_2]$
> - pointer expression: $E \to E_1\uparrow$
>
> **可直接照抄的英文满分答卷**：
> ```text
> Array expression:
> E → E₁[E₂]   { E.type = if E₂.type == integer and E₁.type == array(S, T)
>                         then T
>                         else type_error }
>
> Explanation:
> The index expression E₂ must have type integer, and E₁ must have an array type
> array(S, T) (where S and T are matched from E₁.type). If both hold, the type of
> the expression E is the element type T (the index set S is not used in the result).
> Otherwise, the result is type_error.
>
> Pointer expression:
> E → E₁↑      { E.type = if E₁.type == pointer(T)
>                         then T
>                         else type_error }
>
> Explanation:
> E₁ must have a pointer type pointer(T). If so, the dereferenced expression E has
> type T, the type of the object pointed to. Otherwise, the result is type_error.
> ```
>
> **阅卷避坑核对**：
> - 两条规则的 `else` 一定要写 **`type_error`**！
> - 数组规则结果一定是 **`T`**，绝不要写成 `array(S, T)`！
> - 数组规则两个条件缺一不可：`E₂.type == integer` 和 `E₁.type == array(S, T)`！

> [!example]- 真题验收 2（2025-Autumn Q3(b) · 8 分）
> **原题**：
> Give an algorithm (pseudo code) `sequiv(s, t)` that can be used for testing structural equivalence of arrays, products, pointers and functions. Note that the algorithm should only use the following type constructors:
> - `array(S, T)`: the type of an array with elements of type `T` and index set `S`.
> - `product(T₁, T₂)`: returns $T_1 \times T_2$, if $T_1$ and $T_2$ are type expressions.
> - `function(D, R)`: maps a domain type `D` to a range type `R`.
> - `pointer(T)`: the type "pointer to an object of type `T`".
>
> **可直接照抄的英文满分答卷**：
> ```text
> function sequiv(s, t): boolean;
> begin
>     if s and t are the same basic type then
>         return true
>     else if s = array(S₁, S₂) and t = array(T₁, T₂) then
>         return sequiv(S₁, T₁) and sequiv(S₂, T₂)
>     else if s = product(S₁, S₂) and t = product(T₁, T₂) then
>         return sequiv(S₁, T₁) and sequiv(S₂, T₂)
>     else if s = pointer(S₁) and t = pointer(T₁) then
>         return sequiv(S₁, T₁)
>     else if s = function(S₁, S₂) and t = function(T₁, T₂) then
>         return sequiv(S₁, T₁) and sequiv(S₂, T₂)
>     else
>         return false
> end
>
> Two type expressions are structurally equivalent if they are either the same basic
> type, or are formed by applying the same type constructor to structurally equivalent
> types.
> ```
>
> **对照龙书原图（龙书第 1 版图 6.6，p.354）**：
> ![[龙书1版-图6.6.jpg|560]]
>
> **阅卷避坑核对**：
> - 题面明确说 **only use the following type constructors**，所以一定用 `product(S₁, S₂)` 和 `function(S₁, S₂)`，不要额外多写 `record`！
> - 不要漏掉第一句基本类型出口，也不要漏掉最后的 `else return false`！
