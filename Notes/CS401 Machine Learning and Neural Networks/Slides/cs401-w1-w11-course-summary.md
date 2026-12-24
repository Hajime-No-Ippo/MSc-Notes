# CS401 Machine Learning & Neural Networks: Comprehensive Course Summary (Weeks 1–11)

The CS401 Machine Learning and Neural Networks curriculum provides a rigorous, unified foundation spanning classical statistical learning, modern deep artificial neural networks, unsupervised representation learning, sparse matrix recommenders, and sequential decision-making under reinforcement learning. Across eleven instructional modules, the course bridges mathematical formulations—such as convex cost optimization, gradient calculus, information-theoretic entropy, and dynamic programming—with practical implementation pipelines in Python utilizing NumPy, Pandas, Scikit-Learn, TensorFlow, Keras, and PyTorch.

---

## 1. Supervised Learning Foundations, Linear Models, and Feature Engineering (Weeks 1–3)

Supervised machine learning establishes a mathematical mapping from input feature vectors $x \in \mathbb{R}^n$ to target outputs $y$. The foundational paradigm differentiates between continuous numeric prediction (regression) and discrete categorical assignment (classification).

### Machine Learning Taxonomy and Linear Regression Mechanics
Machine learning algorithms fall into three primary operational paradigms:
* **Supervised Learning**: Models train on labelled datasets $\{(x^{(i)}, y^{(i)})\}_{i=1}^m$ to learn an approximating function $h_\theta(x)$ that minimizes prediction error on unseen data.
* **Unsupervised Learning**: Models process unlabelled inputs $\{x^{(i)}\}_{i=1}^m$ to discover underlying structural properties, density distributions, or latent groupings.
* **Reinforcement Learning**: Autonomous agents evaluate sequential state transitions through environmental feedback to maximize long-term cumulative reward signals.

Linear regression models a continuous target variable $y$ as a linear combination of input features $x_1, x_2, \dots, x_n$ parameterized by weight vector $\theta = [\theta_0, \theta_1, \dots, \theta_n]^T$:

$$h_\theta(x) = \theta_0 + \theta_1 x_1 + \theta_2 x_2 + \dots + \theta_n x_n = \theta^T x$$

To optimize the parameter vector $\theta$, the model evaluates prediction discrepancies using the Least Mean Square (LMS) or Mean Squared Error (MSE) cost function $J(\theta)$:

$$J(\theta) = \frac{1}{2m} \sum_{i=1}^{m} \left( h_\theta(x^{(i)}) - y^{(i)} \right)^2$$

Parameter optimization is achieved through Batch Gradient Descent, which iteratively updates weights in the direction of steepest cost reduction according to learning rate parameter $\alpha$:

$$\theta_j := \theta_j - \alpha \frac{\partial J(\theta)}{\partial \theta_j} = \theta_j - \alpha \frac{1}{m} \sum_{i=1}^{m} \left( h_\theta(x^{(i)}) - y^{(i)} \right) x_j^{(i)}$$

If the learning rate $\alpha$ is chosen too large, gradient updates overshoot the global minimum, causing optimization divergence; if $\alpha$ is excessively small, convergence requires prohibitive computational iterations. For smaller datasets, the optimal parameter vector can be computed directly without iteration via the closed-form Normal Equation:

$$\theta = (X^T X)^{-1} X^T y$$

To ensure computational scalability across large datasets, implementation code replaces sequential loops with vectorized matrix algebra, enabling parallelized hardware execution.

### Data Representation and Feature Engineering Pipelines
Raw real-world datasets cannot be ingested directly into mathematical models without structured pre-processing. Attributes are categorized across distinct structural types:

| Attribute Type | Measurement Characteristics | Pre-processing / Encoding Transformation |
| :--- | :--- | :--- |
| **Categorical (Nominal)** | Unordered discrete categories (e.g., Eye Color, Country) | One-Hot Encoding into binary indicator vectors $x \in \{0, 1\}^k$ |
| **Ordinal** | Ordered discrete ranks (e.g., Education Level, T-Shirt Size) | Integer mapping preserving implicit sequence order |
| **Numerical (Continuous)** | Quantitative scalar measurements (e.g., Income, Temperature) | Feature Scaling via Standardization ($z = \frac{x - \mu}{\sigma}$) or Min-Max Normalization |

Data quality management requires addressing missing values based on their underlying mechanisms:
* **Missing Completely at Random (MCAR)**: Missingness occurs entirely at random across all records; handled via mean/median imputation or record deletion.
* **Missing at Random (MAR)**: Missingness correlates systematically with observed variables within a specific subsample.
* **Not Missing at Random (NMAR)**: Missingness correlates with the missing value itself (e.g., non-reporting of extreme incomes), requiring explicit indicator features.

### Logistic Regression, Loss Convexity, and Regularization
Applying linear regression to binary classification tasks ($y \in \{0, 1\}$) fails because unbounded linear predictions $h_\theta(x) \in (-\infty, +\infty)$ distort decision boundaries when outliers are introduced. Logistic regression resolves this by passing linear combinations through the non-linear Sigmoid activation function $\sigma(z)$, squeezing outputs into valid probability bounds $[0, 1]$:

$$h_\theta(x) = \sigma(\theta^T x) = \frac{1}{1 + e^{-\theta^T x}}$$

The decision threshold assigns binary predictions $\hat{y} = 1$ when $h_\theta(x) \ge 0.5$ (corresponding to $\theta^T x \ge 0$) and $\hat{y} = 0$ otherwise.

Because substituting the non-linear sigmoid hypothesis into a mean squared error cost function produces a non-convex surface filled with local minima, logistic regression employs the Cross-Entropy Loss (Log Loss) derived from Maximum Likelihood Estimation:

$$\text{Cost}(h_\theta(x), y) = \begin{cases} -\ln(h_\theta(x)) & \text{if } y = 1 \\ -\ln(1 - h_\theta(x)) & \text{if } y = 0 \end{cases}$$

Combining both binary conditions yields the global convex cost function $J(\theta)$:

$$J(\theta) = -\frac{1}{m} \sum_{i=1}^{m} \left[ y^{(i)} \ln(h_\theta(x^{(i)})) + (1 - y^{(i)}) \ln(1 - h_\theta(x^{(i)})) \right]$$

To prevent overfitting—where a complex model over-fits training noise and exhibits high variance—$L_2$ Regularization adds a penalty term proportional to the squared magnitude of weight coefficients controlled by hyperparameter $\lambda$:

$$J_{\text{reg}}(\theta) = J(\theta) + \frac{\lambda}{2m} \sum_{j=1}^{n} \theta_j^2$$

Setting $\lambda$ excessively high causes severe model underfitting (high bias) by driving weights near zero, whereas setting $\lambda \to 0$ leaves the model susceptible to overfitting.

---

## 2. Performance Evaluation Metrics and Decision Tree Classifiers (Week 4)

Rigorous performance evaluation requires evaluating trained models on unseen test data to measure true generalization ability and avoid data leakage.

### Evaluation Methodologies and Classification Performance Metrics
Data splitting strategies ensure objective model assessment:
* **Hold-out Test Set**: Partitions available records into distinct training (e.g., 50%–80%) and test subsets.
* **K-Fold Cross-Validation**: Divides data into $K$ equal folds, iteratively training on $K-1$ folds and testing on the remaining fold to average performance metrics.
* **Stratified K-Fold**: Maintains original target class proportions across every fold, essential for imbalanced datasets.
* **Leave-One-Out (LOOCV)**: Sets $K = m$, training on $m-1$ samples and evaluating on a single instance across $m$ iterations.

Binary classification predictions are structured within a $2 \times 2$ Confusion Matrix consisting of True Positives ($TP$), False Positives ($FP$, Type I Error), True Negatives ($TN$), and False Negatives ($FN$, Type II Error).

$$\text{Accuracy} = \frac{TP + TN}{TP + TN + FP + FN}$$

$$\text{Precision} = \frac{TP}{TP + FP}$$

$$\text{Recall (Sensitivity)} = \frac{TP}{TP + FN}$$

$$\text{False Positive Rate} = \frac{FP}{FP + TN}$$

$$\text{F}_1\text{-Score} = 2 \times \frac{\text{Precision} \times \text{Recall}}{\text{Precision} + \text{Recall}}$$

When evaluating imbalanced datasets where accuracy gives a misleading baseline, practitioners utilize Receiver Operating Characteristic (ROC) curves plotting Sensitivity against False Positive Rate across all decision thresholds. The Area Under the Curve (AUC) quantifies threshold-agnostic classification ranking performance.

### Decision Tree Mechanics and Information Theory
Decision Trees build non-parametric hierarchical models by recursively partitioning feature space using Boolean tests at internal nodes until arriving at pure classification decisions at leaf nodes. 

Splitting criteria rely on Information Theory to select attributes that maximize purity. Entropy $H(S)$ measures the uncertainty or impurity of dataset $S$ containing $c$ target classes with class proportions $p_i$:

$$H(S) = \sum_{i=1}^{c} -p_i \log_2(p_i)$$

For a binary classification set with positive proportion $p$, entropy ranges from $0$ (completely pure, $p=0$ or $p=1$) to $1.0$ bit (maximum impurity, $p=0.5$). Information Gain $Gain(S, A)$ measures the expected entropy reduction resulting from partitioning set $S$ along attribute $A$ with subset branches $S_v$:

$$\text{Gain}(S, A) = H(S) - \sum_{v \in \text{Values}(A)} \frac{|S_v|}{|S|} H(S_v)$$

Primary decision tree construction algorithms include:
* **ID3 (Iterative Dichotomiser 3)**: Greedily selects features maximizing raw Information Gain; creates multi-way splits for categorical features but is prone to overfitting due to lack of intrinsic pruning.
* **C4.5**: Successor to ID3 handling continuous features; normalizes Information Gain using Split Information to compute Gain Ratio, preventing bias toward attributes with many fine-grained values.
* **CART (Classification and Regression Trees)**: Constructs binary trees strictly using Gini Impurity $I_G(S) = 1 - \sum p_i^2$, incorporating cost-complexity pruning to constrain tree depth ($\text{max\_depth}$) and leaf size ($\text{min\_samples\_leaf}$).

---

## 3. Deep Learning Foundations and Multi-Layer Neural Networks (Weeks 5–6)

Artificial Neural Networks (ANNs) extend linear models by stacking multi-layer computational units separated by non-linear activation functions, enabling automated hierarchical feature extraction without manual engineering.

### The Artificial Neuron and Multi-Layer Perceptron (MLP)
The foundational building block of neural architectures is the artificial neuron (Perceptron), developed historically by Rosenblatt. A perceptron computes a weighted sum of inputs $x \in \mathbb{R}^n$ with bias $b$, passing the result $z$ through an activation function $g(z)$:

$$z = b + \sum_{i=1}^{n} w_i x_i = w^T x + b, \quad y = g(z)$$

Single-layer perceptrons act as linear classifiers and cannot solve non-linearly separable problems, such as the XOR logic gate. The Multi-Layer Perceptron (MLP) overcomes this limitation by introducing one or more hidden layers between input and output layers:

```
[Input Layer: x] ---> [Hidden Layer 1: h1 = g(W1 x + b1)] ---> [Output Layer: y = g(W2 h1 + b2)]
```

By applying non-linear activation functions at hidden units, an MLP creates intersecting linear hyperplanes that isolate complex non-linear decision regions.

### Non-Linear Activation Functions
Non-linear activation functions transform linear scalar combinations into non-linear feature spaces:
* **Sigmoid**: $\sigma(z) = \frac{1}{1 + e^{-z}}$, maps inputs to $(0, 1)$. Primarily used in binary classification output layers; susceptible to vanishing gradients in deep networks.
* **Rectified Linear Unit (ReLU)**: $R(z) = \max(0, z)$, returns $z$ for positive inputs and $0$ otherwise. Accelerates gradient descent convergence and avoids saturation in positive domains.
* **Softmax**: Multi-class generalization applied at the final output layer of $K$ classes to yield normalized probability distributions:

$$g(z_i) = \frac{e^{z_i}}{\sum_{j=1}^{K} e^{z_j}}$$

### Training Feedforward Networks via Backpropagation
Training feedforward networks requires adjusting weight matrices $W$ and bias vectors $b$ to minimize total empirical loss through three computational steps:

1. **Forward Propagation**: Input tensors pass forward layer-by-layer to compute intermediate activations and final predictions $\hat{y}$.
2. **Loss Calculation**: Prediction error is evaluated against ground truth target $y$ using Mean Squared Error for regression or Categorical Cross-Entropy for multi-class classification.
3. **Backpropagation**: Error signals propagate backward from the output layer to derive gradients of the loss function with respect to every weight parameter using the calculus Chain Rule:

$$\frac{\partial E}{\partial w_{ji}} = \frac{\partial E}{\partial y_j} \cdot \frac{\partial y_j}{\partial z_j} \cdot \frac{\partial z_j}{\partial w_{ji}}$$

Weights are updated iteratively via gradient descent using learning rate $\alpha$:

$$\Delta w_{ji} = -\alpha \frac{\partial E}{\partial w_{ji}}, \quad w_{ji}^{(\text{new})} = w_{ji} + \Delta w_{ji}$$

Modern optimization algorithms, such as Adam (Adaptive Moment Estimation), dynamically adjust individual learning rates per parameter using exponential moving averages of past gradients and squared gradients. Deep network training incorporates Regularization techniques:
* **Dropout**: Randomly deactivates a fraction (e.g., 20%–50%) of hidden neurons during each training step, preventing co-adaptation and reducing overfitting.
* **Batch Normalization**: Normalizes layer input activations across mini-batches, stabilizing internal covariate shift and accelerating convergence.

A standard benchmark application involves handwritten digit classification on the MNIST dataset (60,000 training images of $28 \times 28$ grayscale pixels across 10 output classes).

---

## 4. Computer Vision and Convolutional Neural Networks (Week 7)

Applying fully connected Dense layers directly to high-dimensional visual inputs (e.g., $256 \times 256 \times 3$ color images) causes a parameter explosion that leads to severe overfitting and computational infeasibility. Convolutional Neural Networks (CNNs) resolve this by exploiting spatial locality and structural translation invariance.

### Convolutional Layers, Filtering, and Spatial Feature Maps
CNN architectures process grid-structured image arrays using specialized spatial operation layers:

```
[Input Image] ---> [Convolutional Layer] ---> [Activation (ReLU)] ---> [Pooling Layer] ---> [Dense Classification]
```

* **Convolutional Layer**: Slides small 2D learnable weight matrices (kernels or filters, e.g., $3 \times 3$ or $5 \times 5$) across spatial dimensions, computing localized dot products to extract edge, corner, and texture feature maps.
* **Parameter Sharing**: The same filter weights slide across the entire image grid, drastically reducing parameter counts compared to dense layers.
* **Local Connectivity**: Neurons connect only to localized receptive fields in preceding feature maps.

Spatial output dimensions ($W_{\text{out}} \times H_{\text{out}}$) following a convolution operation depend on input size $W$, filter kernel size $K$, zero-padding $P$, and stride $S$:

$$W_{\text{out}} = \left\lfloor \frac{W - K + 2P}{S} \right\rfloor + 1$$

### Pooling Layers and Canonical Vision Architectures
Pooling layers downsample feature map spatial dimensions while preserving channel depth, reducing computational requirements and providing translation invariance:
* **Max Pooling**: Extracts the maximum scalar value within a localized window (e.g., $2 \times 2$ window with stride 2), retaining dominant features.
* **Average Pooling**: Calculates the mean scalar value across the localized window.

Standard computer vision model evolutions highlight increasing depth and architectural innovations:
1. **LeNet-5**: Early benchmark architecture incorporating alternating convolution and max-pooling layers followed by dense layers for handwritten digit recognition.
2. **VGG**: Stacks homogeneous small $3 \times 3$ filters with deep architecture configurations (16–19 layers).
3. **ResNet (Residual Networks)**: Introduces residual skip connections ($y = F(x) + x$) that allow gradients to flow directly through identity shortcuts, enabling training of ultra-deep networks (e.g., ResNet-50) without vanishing gradients.

---

## 5. Natural Language Processing, Sequential Networks, Transformers, and Transfer Learning (Weeks 8–8a)

Natural language processing (NLP) transforms variable-length sequence data into mathematical representations suitable for sequence modeling and context generation.

### Lexical Representations and Recurrent Neural Networks
Representing words as high-dimensional, sparse one-hot vectors fails to capture semantic closeness. Dense Word Embeddings (e.g., Word2Vec, GloVe) project vocabulary tokens into continuous lower-dimensional vector spaces (e.g., 50–300 dimensions) where spatial proximity reflects semantic relationships.

Sequential modeling historically relied on Simple Recurrent Networks (SRNs / Elman Networks), which maintain an internal hidden state vector $h_t$ acting as memory across sequence steps $t$:

$$h_t = g(W_{hh} h_{t-1} + W_{xh} x_t + b_h)$$

$$y_t = \text{Softmax}(W_{hy} h_t + b_y)$$

However, backpropagation through time (BPTT) in standard RNNs suffers from vanishing and exploding gradients, limiting their ability to capture long-distance contextual dependencies across extended text sequences.

### Transformer Architectures and Self-Attention Mechanics
The Transformer architecture, introduced by Vaswani et al. (2017) in *"Attention is All You Need"*, revolutionized NLP by dispensing with recurrence entirely in favor of parallelized Self-Attention mechanisms.

```
Input Tokens ---> Token Embeddings + Positional Encoding ---> Multi-Head Self-Attention ---> Feed Forward ---> Output
```

Key structural components include:
* **Positional Encoding**: Injects sinusoidal positional signals into input token embeddings to retain word order without sequential looping.
* **Self-Attention Mechanism**: Evaluates dynamic interdependencies across all sequence tokens simultaneously by mapping Query ($Q$), Key ($K$), and Value ($V$) matrix projections:

$$\text{Attention}(Q, K, V) = \text{Softmax}\left( \frac{Q K^T}{\sqrt{d_k}} \right) V$$

* **Encoder-Decoder Stacks**: The Encoder processes the entire source sentence in parallel using multi-head attention; the Decoder generates target tokens sequentially using masked attention to prevent peeking at future tokens.

Despite state-of-the-art linguistic performance, benchmark studies (e.g., GSM-Symbolic) demonstrate that Large Language Models remain fragile when numerical values or context phrasing in mathematical word problems are altered, revealing a reliance on statistical pattern matching over symbolic logical reasoning.

### Transfer Learning and Fine-Tuning Protocols
Transfer Learning repurposes models pre-trained on massive datasets (e.g., ImageNet for vision, BERT for language) as foundational starters for specialized target tasks:

| Adaptation Strategy | Structural Modification | Resource & Data Requirements |
| :--- | :--- | :--- |
| **Feature Extraction (Transfer Learning)** | Freeze pre-trained feature extraction layers; train only newly attached output classification heads. | Small target datasets; minimal computational budget. |
| **Fine-Tuning** | Unfreeze selected or all internal pre-trained layers; update weights using small learning rates ($\alpha$). | Moderate/large target datasets; higher computational budget. |

Implementation in PyTorch leverages `BertTokenizer` for subword tokenization, `TensorDataset` and `DataLoader` for mini-batching, and the `AdamW` optimizer for parameter updates.

---

## 6. Unsupervised Learning, Clustering, and Dimensionality Reduction (Weeks 9–9a)

Unsupervised learning analyzes unlabelled data points $\{x^{(i)}\}_{i=1}^m$ to discover intrinsic structural patterns, natural groupings, or lower-dimensional manifolds without human annotation supervision.

### Centroid-Based K-Means Clustering
K-Means partitions $m$ unlabeled observations into $K$ distinct, non-overlapping clusters where each point belongs to the cluster with the nearest mean vector (centroid $\mu_k$).

The iterative algorithm executes two alternate steps:
1. **Cluster Assignment Step**: Assigns each observation $x^{(i)}$ to its closest centroid using Euclidean distance:

$$c^{(i)} := \arg\min_{k} \left\| x^{(i)} - \mu_k \right\|^2$$

2. **Centroid Update Step**: Recomputes each centroid $\mu_k$ as the mean vector of all data points currently assigned to cluster $k$:

$$\mu_k := \frac{\sum_{i=1}^{m} \mathbb{I}(c^{(i)} = k) x^{(i)}}{\sum_{i=1}^{m} \mathbb{I}(c^{(i)} = k)}$$

The optimization objective minimizes the Within-Cluster Sum of Squares (WCSS), also known as the Distortion Cost Function $J$:

$$J(c, \mu) = \frac{1}{m} \sum_{i=1}^{m} \left\| x^{(i)} - \mu_{c^{(i)}} \right\|^2$$

Because distance calculations are scale-sensitive, numerical features must undergo Feature Normalization beforehand to prevent large-scale attributes from distorting cluster assignments.

Evaluating the optimal number of clusters $K$ relies on diagnostic metrics:
* **Elbow Method**: Plots Distortion Cost $J$ against increasing values of $K$; the "elbow" point indicates diminishing returns in variance reduction.
* **Silhouette Score**: Evaluates cluster cohesion $a(i)$ (mean intra-cluster distance) and separation $b(i)$ (mean nearest-cluster distance) on a scale from $-1$ to $+1$:

$$s(i) = \frac{b(i) - a(i)}{\max(a(i), b(i))}$$

### Dimensionality Reduction and Anomaly Detection
* **Principal Component Analysis (PCA)**: An unsupervised linear transformation that projects high-dimensional data onto lower-dimensional orthogonal axes (principal components) that maximize variance retention.
* **Anomaly Detection**: Models baseline probability density distributions $p(x)$ over normal data; instances with $p(x) < \epsilon$ are flagged as anomalous outliers.

---

## 7. Recommender Systems and Sparse Utility Matrices (Week 10)

Recommender systems predict individual user preferences to filter massive product catalogs into personalized recommendations.

### Utility Matrix Structure and Sparsity Challenges
Recommender systems model interactions between a set of $X$ users and $S$ items within a Utility Matrix $U \in \mathbb{R}^{|X| \times |S|}$:

$$\begin{pmatrix} & \text{Item}_1 & \text{Item}_2 & \text{Item}_3 & \dots & \text{Item}_S \\ \text{User}_1 & 5 & ? & 2 & \dots & ? \\ \text{User}_2 & ? & 4 & ? & \dots & 1 \\ \text{User}_3 & 1 & ? & ? & \dots & 5 \end{pmatrix}$$

Matrix entries record explicit ratings (e.g., 1–5 stars) or implicit behavioral signals (e.g., clicks, views, purchases). Real-world utility matrices are extremely sparse because individual users interact with a tiny fraction of total catalog items. The central task is Matrix Completion: accurately predicting unrated matrix entries.

Challenges include the Cold Start Problem, where recommendation engines struggle to make accurate predictions for new users lacking interaction histories or new items lacking historical ratings.

### Recommendation Filtering Algorithms
Recommendation strategies leverage distinct information signals:

* **Content-Based Filtering**: Builds explicit item profile vectors (e.g., genre, actor features) and matches them against user preference profiles using Cosine Similarity:

$$\text{Cosine Similarity}(x, i) = \frac{x \cdot i}{\|x\| \|i\|}$$

* **Collaborative Filtering**: Operates strictly on historical interaction patterns within the utility matrix without requiring external metadata.
  * **User-Based Collaborative Filtering**: Identifies target user neighbours with similar rating histories, predicting missing ratings via a weighted average of neighbor scores.
  * **Item-Based Collaborative Filtering**: Computes similarity vectors between items based on historical user ratings, predicting a user's rating for item $i$ based on their scores for similar items $j$.

To resolve rater bias (where lenient users rate high and strict users rate low), raw matrices are transformed into Mean-Centred Utility Matrices by subtracting each user's row mean $\bar{r}_x$:

$$\text{sim}(x, y) = \frac{\sum_{s \in S_{xy}} (r_{xs} - \bar{r}_x)(r_{ys} - \bar{r}_y)}{\sqrt{\sum_{s \in S_{xy}} (r_{xs} - \bar{r}_x)^2} \sqrt{\sum_{s \in S_{xy}} (r_{ys} - \bar{r}_y)^2}}$$

Item-based predictions incorporate baseline rating estimates $b_{xi} = \mu + b_x + b_i$ combining global mean rating $\mu$, user bias $b_x$, and item bias $b_i$:

$$r_{xi} = b_{xi} + \frac{\sum_{j \in N(i; x)} s_{ij} (r_{xj} - b_{xj})}{\sum_{j \in N(i; x)} s_{ij}}$$

Deployment considerations must address societal impacts, including filter bubbles that narrow content exposure and automated amplification of unvetted misinformation.

---

## 8. Sequential Decision-Making and Reinforcement Learning (Week 11)

Reinforcement Learning (RL) models an autonomous agent navigating an environment through trial-and-error state transitions to learn optimal decision policies that maximize long-term cumulative rewards.

```
               +-------------------+
               |    Environment    |
               +-------------------+
                 /               \
   State (s_t), /                 \ Reward (r_t)
   Feedback    /                   \
              v                     v
       +---------------------------------+
       |              Agent              |
       +---------------------------------+
                      |
                      | Action (a_t)
                      v
```

### The Markov Decision Process (MDP) Framework
Sequential decision-making is formalized as a Markov Decision Process (MDP) defined by the tuple $(S, A, P, R, \gamma)$:
* $S$: Finite set of environmental states.
* $A$: Finite set of available agent actions.
* $P$: State transition probability matrix $P(s' \mid s, a)$, defining the likelihood of reaching state $s'$ from state $s$ via action $a$.
* $R$: Reward function $R(s, a)$, returning immediate scalar feedback.
* $\gamma \in [0, 1]$: Discount factor prioritizing immediate rewards over delayed future rewards.

The Markov property asserts that future state transitions depend strictly on the current state $s$ and action $a$, independent of historical trajectory.

### Value Functions, Bellman Optimality, and Q-Learning
The agent's goal is to learn an optimal Policy $\pi(s) \to a$ maximizing expected discounted return $G_t = \sum_{k=0}^{\infty} \gamma^k R_{t+k+1}$.

The Action-Value Function $Q(s, a)$ quantifies the expected return of taking action $a$ in state $s$ and following policy $\pi$ thereafter. The Bellman Optimality Equation defines the recursive relationship governing optimal Q-values $Q^*(s, a)$:

$$Q^*(s, a) = R(s, a) + \gamma \max_{a'} Q^*(s', a')$$

Q-Learning is a model-free temporal difference algorithm that estimates optimal Q-values iteratively without requiring prior knowledge of transition probability matrix $P$:

$$Q(s, a) := Q(s, a) + \alpha \left[ R(s, a) + \gamma \max_{a'} Q(s', a') - Q(s, a) \right]$$

To handle continuous or high-dimensional state spaces where tabular Q-tables become intractable, Deep Q-Networks (DQNs) approximate $Q(s, a; \theta)$ using deep neural networks. Stable DQN training incorporates:
* **Experience Replay Buffer**: Stores past transition tuples $(s, a, r, s')$ in a memory buffer, sampling random mini-batches to break temporal correlation during gradient updates.
* **$\epsilon$-Greedy Action Selection**: Balances Exploration (selecting random actions with probability $\epsilon$ to discover new strategies) and Exploitation (selecting $\arg\max_a Q(s, a)$ with probability $1 - \epsilon$ to maximize known rewards).

---

## 9. Comprehensive Course Taxonomy & Concept Matrix

The following reference matrix synthesizes the overarching CS401 curriculum across paradigm objectives, core mathematical formulations, standard evaluation metrics, and canonical benchmark tasks:

| Learning Paradigm | Primary Objective | Mathematical / Optimization Core | Primary Metrics | Representative Tasks & Frameworks |
| :--- | :--- | :--- | :--- | :--- |
| **Linear Regression** | Predict continuous target values | LMS Cost function $J(\theta)$; Batch Gradient Descent | MSE, RMSE, MAE, $R^2$ | Housing Price Prediction (NumPy, Scikit-Learn) |
| **Logistic Regression** | Binary / Multi-class probabilistic classification | Sigmoid $\sigma(z)$; Cross-Entropy Loss; $L_2$ Penalty ($\lambda$) | Accuracy, Log Loss, ROC/AUC | Diabetes Diagnosis, Spam Detection (Scikit-Learn) |
| **Decision Trees** | Non-parametric logical rule partitioning | Entropy $H(S)$; Information Gain; Gini Impurity | Accuracy, Precision, Recall, $F_1$ | UCI Datasets, Cat/Dog Classification (CART, ID3) |
| **Neural Networks (MLP)** | Multi-layer non-linear feature representation | Backpropagation Chain Rule; Adam Optimizer | Categorical Cross-Entropy, Accuracy | MNIST Digit Recognition (TensorFlow, Keras) |
| **Convolutional NNs** | Spatial grid and image feature extraction | 2D Convolutions; Parameter Sharing; Max Pooling | Top-1 / Top-5 Accuracy, Confusion Matrix | Image Classification (LeNet-5, VGG, ResNet) |
| **Transformers & NLP** | Sequence modeling & parallel language generation | Scaled Dot-Product Self-Attention; Positional Encoding | BLEU Score, Cross-Entropy Loss | Sentiment Analysis, Text Generation (BERT, PyTorch) |
| **K-Means Clustering** | Unsupervised partition of unlabelled instances | WCSS Distortion Cost $J$; Centroid Mean Update | Distortion Cost, Silhouette Score | Customer Segmentation, Housing Clusters (Scikit-Learn) |
| **Recommender Systems** | Sparse Utility Matrix completion & ranking | Cosine Similarity; Mean-Centred Bias Adjustments | RMSE, Precision@K, Recall@K | Movie / Product Recommendations (User/Item CF) |
| **Reinforcement Learning**| Sequential decision policy optimization | Bellman Optimality Equation; Temporal Difference | Cumulative Discounted Return $G_t$ | Grid World, Game Engines, Robotics (DQN, MDP) |
