---
cssclasses: [classnote]
tags: [CS424, 期末通关笔记]
---

# 07 · SMT-LIB2 逻辑编码实战（Q1 整题 25 分）

> **本篇定位**：直接锁定 CS424 期末 **Q1 整道大题（25 分 = Q1(a) 10 分 + Q1(b) 15 分）**！Wu 老师 2025–2026 年连续 **4/4 场场场必考**，题型稳如磐石：
> - **Q1(a)（10 分）**：声明整数和布尔变量 + 把 1 条算术表达式和 1 条布尔公式翻成 SMT-LIB2；
> - **Q1(b)（15 分）**：声明未解释函数 + 把 1 条全称量词 $\forall$ 公式和 1 条存在量词 $\exists$ 公式翻成 SMT-LIB2。
>
> **好消息**：你完全不需要写过 Lisp，也不需要精通数理逻辑！SMT-LIB2 只有几条非常机械的“括号拼接规则”。花 30 分钟按本篇练熟，这 25 分比做小学数学题还稳！

> [!abstract] 读完这一篇，你会彻底掌握这 5 件事
> 1. **SMT 与 SMT-LIB2 是什么**：跟 Cyclone 是什么关系，求解器到底帮我们算什么。
> 2. **10 分钟精通 S-表达式（前缀表示法）**：用“画运算树 → 套括号”法把任意算式零失误转成前缀写法。
> 3. **SMT-LIB2 完整语法工具箱**：`declare-const`、`declare-fun`、整数除法 `div`、不等于 `distinct`、蕴含 `=>`、双条件 `=`、`forall` / `exists` 全部一网打尽。
> 4. **新手最容易丢分的 5 大深坑**：双重括号、`forall` 配 `=>` vs `exists` 配 `and`、运算符优先级、纯算术项不能直接 `assert`、自由变量必须声明！
> 5. **括号配对自检法 + 近 4 场真题 Q1(a)(b) 全套满分验收**！

---

## 一、零基础入门：什么是 SMT？什么是 SMT-LIB2？

### 1.1 从 SAT 到 SMT：给布尔求解器装上数学外挂

前面学过，判断一条只含布尔变量（真/假）的逻辑公式有没有解，叫 **SAT（可满足性问题）**，例如 $(a \vee \neg b) \wedge b$ 有解：$a = \text{true}, b = \text{true}$。

但真实世界的程序验证里，不光有真假开关，还有整数、实数、数组、函数！比如：
- “存不存在整数 $x, y$，使得 $3x + y = 10$ 且 $x > 2$？”
- “对所有整数 $x$ 和布尔值 $y$，如果 $Q(x)$ 成立，是否一定有 $P(x, y) \wedge W(y)$？”

**SMT** 全称是 **Satisfiability Modulo Theories（可满足性模理论）**。说人话：它就是在 SAT 求解器的基础上，装上了“整数算术理论”“实数理论”“数组理论”“未解释函数理论”等数学外挂的超级求解器（业界最有名的是微软开源的 **Z3**，正是上一篇 Cyclone 底层调用的引擎！）。

而 **SMT-LIB2** 就是全世界所有 SMT 求解器通用的**标准输入语言**（就像数据库通用 SQL 一样）。你在 Q1 要干的活，就是当一名“翻译官”：把题目给的数学公式，翻译成 Z3 一眼就能读懂的 SMT-LIB2 代码！

> [!summary] 总结
> - **SMT** = Satisfiability Modulo Theories（可满足性模理论），支持在布尔逻辑中混用整数、实数、函数、量词等理论，代表求解器是 **Z3**。
> - **SMT-LIB2** 是和 SMT 求解器对话的标准文本格式；Q1 考的就是“数学公式 → SMT-LIB2 编码”。

---

### 1.2 10 分钟掌握 S-表达式（前缀表示法 Prefix Notation）

SMT-LIB2 借用了 LISP 的语法风格，叫 **S-表达式（S-expression）**，核心规矩只有一条，天下大同：

> **所有运算、比较、函数调用，统统写成 `(运算符 参数1 参数2 ...)`！**

- **平时写法（中缀表示法）**：运算符夹在中间，如 `3 * x + y`，必须靠死背“先乘除后加减”才知道先算谁。
- **SMT-LIB2（前缀表示法）**：运算符永远站在括号里**第一位**，操作数排在后面、**用空格隔开（绝不写逗号！）**。每一对括号就是一棵子树，**彻底没有优先级歧义**！

#### 手把手拆树示范：把 `3 * x + y = 10` 翻译成 SMT-LIB2

遇到任何表达式，只要**从最后算的运算符开始画树，再把每个圆圈变成一对括号**，保证 100% 不错：

```mermaid
flowchart TB
    eq["= (最外层最后算)"] --> plus["+"]
    eq --> ten["10"]
    plus --> mul["*"]
    plus --> y["y"]
    mul --> three["3"]
    mul --> x["x"]
```

从下往上把每个圆圈包成 `(圆圈 左孩子 右孩子)`：
1. 最底层 `3 * x` → `(* 3 x)`
2. 往上加 `y` → `(+ (* 3 x) y)`
3. 最外层等于 `10` → **`(= (+ (* 3 x) y) 10)`**

就是这么简单！下面看几个常见小式子立刻找手感：

| 数学写法 | SMT-LIB2 写法 | 提醒 |
|---|---|---|
| `x + 4` | `(+ x 4)` | 运算符在最前，空格隔开 |
| `x + 4 + y * z` | `(+ x 4 (* y z))` 或 `(+ (+ x 4) (* y z))` | `+` 和 `*` 支持多于 2 个参数，两种都合法！ |
| `-x`（取负） | `(- x)` | 一元负号也要加括号和空格！ |
| `P(x, y)`（函数调用） | `(P x y)` | **函数名放进括号最前面，参数用空格隔开，不要逗号！** |
| `T(x, U(x, y))`（嵌套调用） | `(T x (U x y))` | 括号里再套括号，一目了然！ |

> [!summary] 总结
> - **前缀铁律**：`(运算符/函数名 参数1 参数2 ...)`，参数之间只用**空格**，绝不用逗号！
> - **拆树法**：把最后算的符号放最外层括号，先算的放里层括号，永不出错。

---

## 二、SMT-LIB2 必备语法工具箱（逐个核对考试真题！）

### 2.1 声明变量（常量）与未解释函数

SMT-LIB2 是**强静态类型**语言，任何变量或函数在使用前都必须先声明类型！记住三个基本类型名（**首字母必须大写！**）：
- **`Int`**：整数（不是 `int` 或 `integer`！）
- **`Bool`**：布尔值（不是 `bool` 或 `boolean`！）
- **`Real`**：实数（浮点）

#### (1) 声明变量 / 常量：`declare-const` 与 `declare-fun`

声明整数变量 `x` 和布尔变量 `a`，有两种完全等价的标准写法：

```smt2
; 写法 1（最清晰，强烈推荐考试使用！）
(declare-const x Int)
(declare-const a Bool)

; 写法 2（等价写法：把常量看作 0 个参数的函数！）
(declare-fun x () Int)
(declare-fun a () Bool)
```

> [!tip] 怎么快速记住 `declare-const` 和 `declare-fun` 的关系？
> 在数理逻辑里，一个变量/常量 `x` 就是“吃 0 个参数 `()`、吐一个 `Int`”的零元函数！所以 `(declare-const x Int)` 就是 `(declare-fun x () Int)` 的语法糖，Z3 完全等价支持。考试写 `declare-const` 少写一对空括号，最不容易出错！

#### (2) 声明未解释函数 / 谓词：`declare-fun`（Q1(b) 必考！）

如果公式里出现了函数名（如 $P(x, y)$、$T(x)$、$U(x, y)$），用 **`declare-fun`** 声明它们的“参数类型列表”和“返回类型”：

```smt2
(declare-fun 函数名 (参数类型1 参数类型2 ...) 返回类型)
```

看清两个细节：**参数类型列表用一对圆括号包起来，中间只写类型名、不写参数名、用空格隔开！**

对照近 4 场 Q1(b) 真题里的真实函数声明：

| 数学用法与题面说明 | 参数类型 | 返回类型 | SMT-LIB2 声明 |
|---|---|---|---|
| `Q(x)`，其中 `x: Int`，返回布尔 | 1 个 `Int` | `Bool` | `(declare-fun Q (Int) Bool)` |
| `P(x, y)`，其中 `x: Int, y: Bool`，返回布尔 | `Int` 和 `Bool` | `Bool` | `(declare-fun P (Int Bool) Bool)` |
| `W(y)`，其中 `y: Bool`，返回布尔 | 1 个 `Bool` | `Bool` | `(declare-fun W (Bool) Bool)` |
| `T(x)`，其中 `x: Int`，返回整数 | 1 个 `Int` | `Int` | `(declare-fun T (Int) Int)` |
| `U(x, y)`，其中 `x: Int, y: Int`，返回整数 | 两个 `Int` | `Int` | `(declare-fun U (Int Int) Int)` |
| `T(x, U(x, y))`，`U` 返回整数，`T` 返回整数 | `x` 是 `Int`，`U(x,y)` 也是 `Int` | `Int` | `(declare-fun T (Int Int) Int)` |

> [!summary] 总结
> - 基本类型首字母大写：**`Int`**、**`Bool`**、**`Real`**。
> - 变量声明：`(declare-const x Int)`（等价于 `(declare-fun x () Int)`）。
> - 函数声明：`(declare-fun f (参数类型们) 返回类型)`——括号里**只写类型、空格隔开、不写参数名、不写逗号**！

---

### 2.2 算术运算符、比较符与布尔逻辑符全表

#### (1) 算术与比较运算符

| 数学符号 | SMT-LIB2 运算符 | 示例 | ⚠️ 避坑提醒 |
|---|---|---|---|
| $+, -, \times$ | `+`, `-`, `*` | `(+ x (* y 20))` | `+` 和 `*` 支持多个参数；一元负号写 `(- x)` |
| 整数除法 $x / z$ | **`div`** | **`(div x z)`** | **超级大坑！** `Int` 除法必须用 **`div`**，不能用 `/`！ |
| 整数取模 $x \bmod z$ | `mod` | `(mod x z)` | 仅用于 `Int` |
| 实数除法 $r_1 / r_2$ | `/` | `(/ r1 r2)` | **`/` 只用于 `Real`（实数）！** |
| $=, <, \le, >, \ge$ | `=`, `<`, `<=`, `>`, `>=` | `(>= (+ x y) (+ z y))` | 等于就是一个 `=`（**不是 `==`！**） |
| 不等于 $\neq$ | **`distinct`** 或 **`(not (= ...))`** | `(distinct a b)` 或 `(not (= a b))` | **SMT-LIB2 没有 `!=`！** 两种标准写法都满分！ |

#### (2) 布尔逻辑运算符

| 数学符号 | 名称 | SMT-LIB2 运算符 | 示例 | ⚠️ 避坑提醒 |
|---|---|---|---|---|
| $\wedge$ | 与（and） | `and` | `(and a b)` | 支持多参数，如 `(and a b c)` |
| $\vee$ | 或（or） | `or` | `(or a b c)` | 支持多参数，如 `(or a b c)` |
| $\neg$ | 非（not） | `not` | `(not a)` | 只能接 **1** 个参数 |
| $\to$ | 蕴含（implies） | **`=>`** | **`(=> a c)`** | **绝不是 `->`！** 是等号加大于号 `=>`！ |
| $\leftrightarrow$ | 当且仅当（iff） | **`=`** | **`(= p q)`** | **SMT-LIB2 里布尔双条件就是 `=`！** |
| $\oplus$ | 异或（xor） | `xor` | `(xor a b)` | 两者不同为真 |
| $\top, \bot$ | 真、假常量 | `true`, `false` | `true`, `false` | **全小写**（区别于类型名 `Bool`！） |

#### (3) ⚠️ 数学公式没有括号时的默认优先级（必背！）

真题经常省略括号，比如 $\neg(a \wedge b \vee c)$ 或 $Q(x) \to P(x, y) \wedge W(y)$！在转前缀括号之前，必须先按数理逻辑标准优先级把隐含括号补出来：

$$\underbrace{\neg}_{\text{最高}} \;\;>\;\; \underbrace{\wedge}_{\text{其次}} \;\;>\;\; \underbrace{\vee}_{\text{再其次}} \;\;>\;\; \underbrace{\to}_{\text{蕴含}} \;\;>\;\; \underbrace{\leftrightarrow}_{\text{最低}}$$

- **真题实战 1（2025-01 & 2025-Autumn Q1(a)）**：$\neg(a \wedge b \vee c)$
  - 括号里 $\wedge$ 优先于 $\vee$，所以其实是 $\neg((a \wedge b) \vee c)$！
  - 翻译：**`(not (or (and a b) c))`**（绝不能写成 `(not (and a (or b c)))`！）
- **真题实战 2（2025-Autumn & 2026-Autumn Q1(b)）**：$Q(x) \to P(x, y) \wedge W(y)$
  - $\wedge$ 优先于 $\to$，所以其实是 $Q(x) \to (P(x, y) \wedge W(y))$！
  - 翻译：**`(=> (Q x) (and (P x y) (W y)))`**！

> [!summary] 总结
> - **四大符号易错榜**：整数除法用 **`div`**（不是 `/`）、等于用 **`=`**（不是 `==`）、不等于用 **`distinct`** 或 **`(not (= ...))`**（不是 `!=`）、蕴含用 **`=>`**（不是 `->`）、布尔等价直接用 **`=`**！
> - **优先级口诀**：**非 > 与 > 或 > 蕴含 > 双条件**。

---

### 2.3 量词（Quantifiers — Q1(b) 15 分核武器！）

Q1(b) 的 15 分，核心就是这两个量词关键字：**`forall`**（全称 $\forall$，“对所有”）和 **`exists`**（存在 $\exists$，“存在某个”）。

**精确语法格式**：
```smt2
(forall ((变量1 类型1) (变量2 类型2) ...) 布尔公式主体)
(exists ((变量1 类型1) (变量2 类型2) ...) 布尔公式主体)
```

对照两个最简真题例子：
- $\forall x : Int, y : Bool.\ \Phi(x, y)$ → `(forall ((x Int) (y Bool)) ...)`
- $\exists x : Int, y : Int.\ \Psi(x, y)$ → `(exists ((x Int) (y Int)) ...)`

#### ⚠️ 新手写量词的 3 大头号深坑（每踩一个直接扣大半！）

##### 深坑 1：少写一层括号！——记住“双重括号”！
- **错误**：`(forall (x Int) (> x 0))` ❌（把 `x` 当成了参数列表里的第一个变量定义，直接语法错！）
- **正确**：`(forall ((x Int)) (> x 0))` ✅
- **为什么必须是两层括号？** 外层括号 `(...)` 包住的是**整个变量声明列表**，内层每一个 `(x Int)` 才是列表里的**单个变量项**！即使只有一个变量，列表的外壳括号也绝不能省！

##### 深坑 2：带条件限制时，`forall` 与 `exists` 配的连接词完全不同！
假设我们要翻译两句带条件的逻辑话（设自定义类型 `(declare-sort Animal 0)`，谓词 `Cat`、`Climb` 接收 `Animal` 返回 `Bool`，分别表示“$x$ 是猫”“$x$ 会爬树”）：

1. **全称命题**：“**所有**的猫都会爬树”（对任意 $x$，**如果**它是猫，**那么**它会爬树）
   - ✅ **正确（`forall` 配 `=>`）**：
     ```smt2
     (forall ((x Animal)) (=> (Cat x) (Climb x)))
     ```
   - ❌ **错写成 `and` 会发生什么？**
     `(forall ((x Animal)) (and (Cat x) (Climb x)))` 的意思是“宇宙里**所有动物全都是猫**，而且都会爬树”——只要世界上有哪怕一只狗，这句话立刻变成**假**！

2. **存在命题**：“**存在**一只会爬树的猫”（存在某个 $x$，它**既是**猫，**并且**会爬树）
   - ✅ **正确（`exists` 配 `and`）**：
     ```smt2
     (exists ((x Animal)) (and (Cat x) (Climb x)))
     ```
   - ❌ **错写成 `=>` 会发生什么？**
     `(exists ((x Animal)) (=> (Cat x) (Climb x)))`——只要找一条鱼（`Cat(鱼) = false`），在逻辑里“假推出任何东西都为真”（`false => anything` 为 `true`），哪怕全世界一只猫都没有，这句话也瞬间变成**永真废话**！

> [!important] 终身难忘的黄金口诀！
> - **全称 `forall` 永远配蕴含 `=>`**（如果满足条件，那么成立）！
> - **存在 `exists` 永远配合取 `and`**（存在一个既满足条件、又满足结论的）！

##### 深坑 3：绑定变量 vs 自由变量！
- 出现在 `forall ((x Int) (y Bool))` 里面的 `x` 和 `y` 是**绑定变量（Bound Variables）**，作用域只在这个量词括号内，**不需要**在外面再写 `(declare-const x Int)`！
- 但如果量词主体里冒出了一个**没有被任何量词绑定的变量**（**自由变量 Free Variable**），比如 2025-01 Q1(b) 的：
  $$\exists x : Int.\ T(x) + U(x, y) > V(y)$$
  这里 `x` 被 `exists` 绑定了，但 `y` 没有！此时**必须**在前面全局声明 `(declare-const y Int)`，否则 Z3 报错“未声明的标识符 `y`”！（到了 2026 版，Wu 老师把题面修正成了 $\exists x : Int, y : Int.\ \dots$，这时 `x, y` 都被绑定了，就都不用 `declare-const` 了！）

> [!summary] 总结
> - **量词结构**：`(forall ((x Int) (y Bool)) 主体)` 与 `(exists ((x Int)) 主体)`。
> - **三大铁律**：① 变量列表**双重括号** `((x Int))`；② **`forall` 配 `=>`，`exists` 配 `and`**；③ **绑定变量不需全局声明，自由变量必须 `declare-const`**！

---

### 2.4 断言 `(assert ...)`、求解 `(check-sat)` 与“纯整数项”陷阱

把一条布尔公式交给 Z3 求解的完整程序骨架长这样：

```smt2
(declare-const a Bool)
(declare-const b Bool)
(declare-const c Bool)
(assert (not (or (and a b) c)))
(check-sat)
; 可选：(get-model)   ; 若输出 sat，打印一组让公式为真的变量取值
```

#### ⚠️ 超级考场避坑：题面给了一个“纯算术项”怎么办？（如 2025-01 / 2025-Autumn / 2026-Autumn Q1(a)）

你会发现近 4 场里有 3 场的 Q1(a) 第一小题只给了一个**没有比较符的纯整数算式**：
- 2025-01 Q1(a)：$x + 4 + y * z$
- 2025-Autumn Q1(a)：$5 + x * z + y$
- 2026-Autumn Q1(a)：$x / z + y * 20$

**注意！`(assert ...)` 的参数必须是 `Bool` 类型！** 如果你把一个 `Int` 算式直接塞进 `(assert (+ x 4 (* y z)))`，在严格的 SMT-LIB2 求解器（Z3）里会直接报类型错误：`expected Bool, got Int`！

**考试最稳妥的满分写法**（进退两全、绝不扣分）：
1. 先按题面要求声明所有整数变量：
   ```smt2
   (declare-const x Int)
   (declare-const y Int)
   (declare-const z Int)
   ```
2. 紧接着清晰写出该算术项的 SMT-LIB2 编码（例如 `(+ x 4 (* y z))`），并用注释或 `(define-fun ...)` 补一句说明（比如 `; As an arithmetic term (not a Bool formula, so it cannot be directly asserted):` 或用 `(define-fun expr () Int (+ x 4 (* y z)))` 定义该表达式）。
3. 至于第二小题（布尔公式）以及 2026-01 Q1(a) 的不等式、所有 Q1(b) 的量词公式，它们本身都是 **`Bool`** 类型，**一律用 `(assert ...)` 包起来**，最后加上 `(check-sat)`！

> [!summary] 总结
> - **`(assert ...)` 只能接收 `Bool` 表达式**，结尾配 `(check-sat)`（可选 `(get-model)`）。
> - 遇到纯整数算式（如 `5 + x * z + y`），先 `declare-const` 声明 `Int` 变量，再写前缀项 `(+ 5 (* x z) y)` 或 `(define-fun ...)`，不要硬塞进 `(assert ...)`。

---

## 三、阶梯式实战演练与“括号归零自检法”

### 3.1 四级阶梯手把手翻译（由浅入深！）

#### 阶梯 1：算术表达式（含整数除法！）
- **题目**：$x / z + y * 20$（`x, y, z : Int`）
- **拆步**：
  1. 变量声明：`x, y, z` 全是 `Int`；
  2. 乘除优先于加法：`x / z` 是整数除法 → `(div x z)`；`y * 20` → `(* y 20)`；
  3. 最外层相加 → `(+ (div x z) (* y 20))`。
- **完整代码**：
  ```smt2
  (declare-const x Int)
  (declare-const y Int)
  (declare-const z Int)
  (define-fun expr () Int (+ (div x z) (* y 20)))
  ```

#### 阶梯 2：带前提条件的不等式（`... where ...`）
- **题目**（2026-01 Q1(a)）：$x + y \ge z + y \text{ where } x \ge y \wedge y \ge z$（`x, y, z : Int`）
- **理解**：英文 *"A where B"* 在逻辑编码里表示“当条件 $B$ 成立时，有 $A$ 成立”，即蕴含式 $(x \ge y \wedge y \ge z) \to (x + y \ge z + y)$！
- **完整代码**：
  ```smt2
  (declare-const x Int)
  (declare-const y Int)
  (declare-const z Int)
  (assert (=> (and (>= x y) (>= y z))
              (>= (+ x y) (+ z y))))
  (check-sat)
  ```

#### 阶梯 3：复杂布尔逻辑
- **题目**（2026-Autumn Q1(a)）：$\neg(a \vee b \vee c) \wedge (a \to c)$（`a, b, c : Bool`）
- **拆步**：
  1. 左半 $\neg(a \vee b \vee c)$ → `(not (or a b c))`
  2. 右半 $a \to c$ → `(=> a c)`
  3. 中间用 `and` 联结 → `(and (not (or a b c)) (=> a c))`
- **完整代码**：
  ```smt2
  (declare-const a Bool)
  (declare-const b Bool)
  (declare-const c Bool)
  (assert (and (not (or a b c)) (=> a c)))
  (check-sat)
  ```

#### 阶梯 4：嵌套函数调用 + 量词 + 不等于（最难档！）
- **题目**（2026-01 Q1(b)）：$\exists x : Int, y : Int.\ T(x, U(x, y)) \neq V(y)$（`T, U, V` 返回 `Int`）
- **拆步**：
  1. 推函数签名：
     - `U(x, y)` 吃两个 `Int`，吐 `Int` → `(declare-fun U (Int Int) Int)`
     - `T(x, U(x, y))` 吃 `x` (`Int`) 和 `U(...)` 的返回值 (`Int`)，吐 `Int` → `(declare-fun T (Int Int) Int)`
     - `V(y)` 吃 1 个 `Int`，吐 `Int` → `(declare-fun V (Int) Int)`
  2. 翻内层调用：`T(x, U(x, y))` → `(T x (U x y))`；`V(y)` → `(V y)`；
  3. 翻不等于：`(distinct (T x (U x y)) (V y))`（或 `(not (= (T x (U x y)) (V y)))`）；
  4. 套 `exists`（记住双重括号 `((x Int) (y Int))`！）与 `assert`！
- **完整代码**：
  ```smt2
  (declare-fun T (Int Int) Int)
  (declare-fun U (Int Int) Int)
  (declare-fun V (Int) Int)
  (assert (exists ((x Int) (y Int))
                  (distinct (T x (U x y)) (V y))))
  (check-sat)
  ```

> [!summary] 总结
> - 翻译顺序永远是：**① 声明类型/函数 → ② 由内向外翻子表达式 → ③ 逐层套括号与量词 → ④ 外包 `assert` 与 `check-sat`**。
> - 推嵌套函数签名（如 `T(x, U(x, y))`）时，先看最里层 `U` 的返回类型，它就是外层 `T` 第 2 个参数的类型！

---

### 3.2 考场救命绝招：括号配对“+1 / -1 归零自检法”

纸笔考试没有编辑器帮你高亮匹配括号，多写或少写一个 `)` 是 Q1 头号失分原因！写完每一条 `(assert ...)` 后，用笔尖从左到右扫一遍，在心里做加减法：
- 遇到左括号 `(` → 计数 **`+1`**
- 遇到右括号 `)` → 计数 **`-1`**
- **合格标准**：① 中途任何时候计数**不能小于 0**；② 中途在公式结束前**不能提前归 0**；③ 扫到最后一个右括号时**恰好归 0**！

现场示范检查 `(assert (forall ((x Int) (y Bool)) (=> (Q x) (and (P x y) (W y)))))`：

```text
(assert (forall ((x Int) (y Bool)) (=> (Q x) (and (P x y) (W y)))))
1       2       34     3 4      32 3   4   3 4    5     4 5   43210  ← 完美归 0！
```

只要花 5 秒扫一遍数字，括号平衡错误率为 **0%**！

> [!summary] 总结
> - **左 `(` 加 1、右 `)` 减 1**，中途不小于 0、收尾恰好归 0！
> - 还可以多行缩进对齐（把 `assert`、`forall`、`=>` 的子句换行缩进），考官看得舒服，自己也绝不数错括号！

---

## 四、考前速查卡与自测检验

### 4.1 一页速查卡

| 类别 | 写法 | 易错提醒 |
|---|---|---|
| **基本类型** | `Int`, `Bool`, `Real` | 首字母大写 |
| **变量声明** | `(declare-const x Int)` | 等价于 `(declare-fun x () Int)`；量词绑定变量无需声明，自由变量必须声明 |
| **函数声明** | `(declare-fun P (Int Bool) Bool)` | 括号里只写参数类型，空格隔开，无逗号 |
| **算术运算** | `+`, `-`, `*`, `div`, `mod`, `/` | `Int` 除法用 **`div`**，`/` 仅限 `Real`；负号 `(- x)` |
| **比较运算** | `=`, `<`, `<=`, `>`, `>=`, `distinct` | 等于是 `=`；不等于是 `distinct` 或 `(not (= a b))`（无 `!=`） |
| **布尔运算** | `and`, `or`, `not`, `=>`, `=`, `xor`, `true`, `false` | 蕴含是 **`=>`**，双条件是 **`=`**；优先级 $\neg > \wedge > \vee > \to > \leftrightarrow$ |
| **量词** | `(forall ((x Int)) ...)` / `(exists ((x Int)) ...)` | **双重括号**；**`forall` 配 `=>`**，**`exists` 配 `and`** |
| **断言与求解** | `(assert <Bool>)` + `(check-sat)` | `assert` 内必须是 `Bool`！ |

### 4.2 折叠自测题（先独立写代码，再点开对照！）

> [!question]- 自测 1：判断并改正下面 SMT-LIB2 代码里的 4 处语法错误
> 目标公式：$\forall x : Int.\ (x > 0) \to (f(x) \neq 0)$，其中 $f$ 接收整数返回整数。
> ```smt2
> (declare-fun f (x: Int) int)
> (assert (forall (x Int) (-> (> x 0) (!= (f x) 0))))
> (check-sat)
> ```
>
> **参考答案**（共 4 处致命错误）：
> 1. `(declare-fun f (x: Int) int)` 错：不能写参数名 `x:`，且类型名必须大写 `Int` → 改为 **`(declare-fun f (Int) Int)`**。
> 2. `(forall (x Int) ...)` 错：漏了双重括号 → 改为 **`(forall ((x Int)) ...)`**。
> 3. `(-> ...)` 错：蕴含运算符不是 `->` → 改为 **`(=> ...)`**。
> 4. `(!= ...)` 错：SMT-LIB2 没有 `!=` → 改为 **`(distinct (f x) 0)`** 或 **`(not (= (f x) 0))`**。
>
> 修正后的完整代码：
> ```smt2
> (declare-fun f (Int) Int)
> (assert (forall ((x Int)) (=> (> x 0) (distinct (f x) 0))))
> (check-sat)
> ```

> [!question]- 自测 2：带条件限制的量词翻译
> 已知谓词 `Even(x)` 表示“整数 $x$ 是偶数”，`Prime(x)` 表示“整数 $x$ 是质数”。请把下面两句话翻译成 SMT-LIB2：
> 1. “存在一个既是偶数又是质数的整数。”
> 2. “所有大于 2 的偶数都不是质数。”
>
> **参考答案**：
> ```smt2
> (declare-fun Even (Int) Bool)
> (declare-fun Prime (Int) Bool)
>
> ; 1. 存在配 and！
> (assert (exists ((x Int)) (and (Even x) (Prime x))))
>
> ; 2. 全称配 =>！
> (assert (forall ((x Int)) (=> (and (> x 2) (Even x)) (not (Prime x)))))
> (check-sat)
> ```

> [!question]- 自测 3：双条件 $\leftrightarrow$ 与一元负号
> 把布尔与算术混合公式 $(x + (-y) = 0) \leftrightarrow (x = y)$（其中 $x, y$ 为整数）编码成 SMT-LIB2。
>
> **参考答案**：
> ```smt2
> (declare-const x Int)
> (declare-const y Int)
> (assert (= (= (+ x (- y)) 0) (= x y)))
> (check-sat)
> ```
> （提示：最外层 `=` 表示布尔双条件 $\leftrightarrow$，里面两个 `=` 表示整数相等！）

---

## 五、期末真题全套实战验收（近 4 场 Q1 全收录！）

原题汇总见：[[classnote/CS424/往年题/按主题/08-SMT-LIB编码|往年题 · 08 SMT-LIB 编码]]。下面每一段代码均已通过 S-表达式解析与括号平衡校验！

> [!example]- 真题验收 1（2026-01 Q1(a) 10 分 + Q1(b) 15 分 = 25 分）
> **Q1(a) 原题**：`x, y, z : Int`，`a, b, c : Bool`
> - $x + y \ge z + y \text{ where } x \ge y \wedge y \ge z$
> - $(\neg a \vee \neg b \vee c) \wedge (a \vee \neg c)$
>
> **Q1(a) 满分代码**：
> ```smt2
> ; Formula 1: x + y >= z + y where x >= y /\ y >= z
> (declare-const x Int)
> (declare-const y Int)
> (declare-const z Int)
> (assert (=> (and (>= x y) (>= y z)) (>= (+ x y) (+ z y))))
> (check-sat)
>
> ; Formula 2: (~a \/ ~b \/ c) /\ (a \/ ~c)
> (declare-const a Bool)
> (declare-const b Bool)
> (declare-const c Bool)
> (assert (and (or (not a) (not b) c) (or a (not c))))
> (check-sat)
> ```
>
> **Q1(b) 原题**：`P, Q, Z` 返回 `Bool`，`T, U, V` 返回 `Int`
> - $\forall x : Int, y : Bool.\ P(x, y) \to (Q(y) \wedge Z(y))$
> - $\exists x : Int, y : Int.\ T(x, U(x, y)) \neq V(y)$
>
> **Q1(b) 满分代码**：
> ```smt2
> ; Formula 1
> (declare-fun P (Int Bool) Bool)
> (declare-fun Q (Bool) Bool)
> (declare-fun Z (Bool) Bool)
> (assert (forall ((x Int) (y Bool))
>                 (=> (P x y) (and (Q y) (Z y)))))
> (check-sat)
>
> ; Formula 2
> (declare-fun T (Int Int) Int)
> (declare-fun U (Int Int) Int)
> (declare-fun V (Int) Int)
> (assert (exists ((x Int) (y Int))
>                 (distinct (T x (U x y)) (V y))))
> ; 注：(distinct ...) 也可写成 (not (= (T x (U x y)) (V y)))，两者等价！
> (check-sat)
> ```

> [!example]- 真题验收 2（2026-Autumn Q1(a) 10 分 + Q1(b) 15 分 = 25 分）
> **Q1(a) 原题**：`x, y, z : Int`，`a, b, c : Bool`
> - $x / z + y * 20$
> - $\neg(a \vee b \vee c) \wedge (a \to c)$
>
> **Q1(a) 满分代码**：
> ```smt2
> ; Formula 1: x / z + y * 20 (Int division uses div!)
> (declare-const x Int)
> (declare-const y Int)
> (declare-const z Int)
> (define-fun expr1 () Int (+ (div x z) (* y 20)))
> ; 注：纯整数算术项不能直接放入 (assert ...)，这里写出合法前缀项 (+ (div x z) (* y 20))
>
> ; Formula 2: ~(a \/ b \/ c) /\ (a -> c)
> (declare-const a Bool)
> (declare-const b Bool)
> (declare-const c Bool)
> (assert (and (not (or a b c)) (=> a c)))
> (check-sat)
> ```
>
> **Q1(b) 原题**：`Q, P, W` 返回 `Bool`，`T, V, U` 返回 `Int`
> - $\forall x : Int, y : Bool.\ Q(x) \to P(x, y) \wedge W(y)$
> - $\exists x : Int, y : Int.\ T(x) * V(x, y) > U(y)$
>
> **Q1(b) 满分代码**：
> ```smt2
> ; Formula 1 (/\ binds tighter than ->)
> (declare-fun Q (Int) Bool)
> (declare-fun P (Int Bool) Bool)
> (declare-fun W (Bool) Bool)
> (assert (forall ((x Int) (y Bool))
>                 (=> (Q x) (and (P x y) (W y)))))
> (check-sat)
>
> ; Formula 2
> (declare-fun T (Int) Int)
> (declare-fun V (Int Int) Int)
> (declare-fun U (Int) Int)
> (assert (exists ((x Int) (y Int))
>                 (> (* (T x) (V x y)) (U y))))
> (check-sat)
> ```

> [!example]- 真题验收 3（2025-01 & 2025-Autumn Q1(a)(b) 重点差异对照！）
> **2025-01 Q1(a) + Q1(b) 易错点对照**：
> - Q1(a) 的 $x + 4 + y * z$ → `(declare-const x Int)` 等 + `(+ x 4 (* y z))`（2025-Autumn 是 $5 + x * z + y$ → `(+ 5 (* x z) y)`）。
> - Q1(a) 的 $\neg(a \wedge b \vee c)$ → **注意 $\wedge$ 优先于 $\vee$！**
>   ```smt2
>   (declare-const a Bool)
>   (declare-const b Bool)
>   (declare-const c Bool)
>   (assert (not (or (and a b) c)))
>   (check-sat)
>   ```
> - 2025-01 Q1(b) 第一条：$\forall x : Int, y : Bool.\ P(x) \to Q(x, y) \wedge W(y)$（注意与 2025-Autumn / 2026-Autumn 相比，`P` 与 `Q` 的角色正好对调！）。
>   ```smt2
>   (declare-fun P (Int) Bool)
>   (declare-fun Q (Int Bool) Bool)
>   (declare-fun W (Bool) Bool)
>   (assert (forall ((x Int) (y Bool))
>                   (=> (P x) (and (Q x y) (W y)))))
>   (check-sat)
>   ```
> - 2025-01 Q1(b) 第二条：$\exists x : Int.\ T(x) + U(x, y) > V(y)$——**注意 `y` 是自由变量！必须额外 `declare-const`！**
>   ```smt2
>   (declare-const y Int)
>   (declare-fun T (Int) Int)
>   (declare-fun U (Int Int) Int)
>   (declare-fun V (Int) Int)
>   (assert (exists ((x Int))
>                   (> (+ (T x) (U x y)) (V y))))
>   (check-sat)
>   ```
> - 2025-Autumn Q1(b) 第一条与 2026-Autumn 完全相同；第二条 $\exists x : Int.\ T(x) * V(x, y) > U(y)$ 同样含自由变量 `y`，需额外声明 `(declare-const y Int)`：
>   ```smt2
>   (declare-const y Int)
>   (declare-fun T (Int) Int)
>   (declare-fun V (Int Int) Int)
>   (declare-fun U (Int) Int)
>   (assert (exists ((x Int))
>                   (> (* (T x) (V x y)) (U y))))
>   (check-sat)
>   ```
