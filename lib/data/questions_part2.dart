import '../models/question.dart';

// ── Backend Web Development ───────────────────────────────────────────────────
const List<Question> backendQuestions = [
  Question(
    id: 1,
    text: 'What is the main advantage of database connection pooling?',
    options: [
      'It encrypts database connections',
      'It reuses existing connections to reduce overhead',
      'It replicates data across servers',
      'It auto-scales the database',
    ],
    correctIndex: 1,
    explanation: 'Connection pooling maintains a pool of reusable connections, avoiding the costly overhead of creating a new connection per request.',
  ),
  Question(
    id: 2,
    text: 'In REST API design, which HTTP method is idempotent AND safe?',
    options: ['POST', 'PUT', 'GET', 'PATCH'],
    correctIndex: 2,
    explanation: 'GET is both safe (no side effects) and idempotent (same result no matter how many times called). PUT is idempotent but not safe.',
  ),
  Question(
    id: 3,
    text: 'What does "N+1 query problem" mean in ORM usage?',
    options: [
      'Running N migrations at once',
      'Using N joins in one query',
      'Having N database replicas',
      'Fetching a list then making N extra queries for related data',
    ],
    correctIndex: 1,
    explanation: 'N+1 occurs when you fetch N records then issue one extra query per record to get related data — solved with eager loading / JOINs.',
  ),
  Question(
    id: 4,
    text: 'Which JWT part contains the actual user claims (data)?',
    options: ['Header', 'Payload', 'Signature', 'Footer'],
    correctIndex: 1,
    explanation: 'A JWT has three parts: header (algorithm), payload (claims/data), and signature (verification). Claims live in the payload.',
  ),
  Question(
    id: 5,
    text: 'What is the purpose of database indexing?',
    options: [
      'To backup data automatically',
      'To enforce foreign keys',
      'To compress table storage',
      'To speed up read queries by creating lookup structures',
    ],
    correctIndex: 1,
    explanation: 'Indexes create auxiliary data structures (e.g. B-trees) that allow the database to find rows without scanning the entire table.',
  ),
  Question(
    id: 6,
    text: 'In microservices architecture, what pattern prevents cascading failures between services?',
    options: ['Load balancer', 'Circuit breaker', 'API gateway', 'Message queue'],
    correctIndex: 1,
    explanation: 'The circuit breaker pattern stops requests to a failing service after a threshold, allowing it to recover without cascading failures.',
  ),
  Question(
    id: 7,
    text: 'What does ACID stand for in database transactions?',
    options: [
      'Automated, Consistent, Isolated, Durable',
      'Async, Cached, Indexed, Distributed',
      'Atomicity, Consistency, Isolation, Durability',
      'Available, Consistent, Integrated, Dependable',
    ],
    correctIndex: 1,
    explanation: 'ACID guarantees that database transactions are processed reliably: Atomic (all-or-nothing), Consistent, Isolated, and Durable.',
  ),
  Question(
    id: 8,
    text: 'Which caching strategy writes data to cache and database simultaneously?',
    options: ['Cache-aside', 'Write-through', 'Write-back (write-behind)', 'Read-through'],
    correctIndex: 1,
    explanation: 'Write-through updates the cache and the database at the same time, ensuring consistency at the cost of slightly higher write latency.',
  ),
  Question(
    id: 9,
    text: 'What is the purpose of a message broker like RabbitMQ or Kafka?',
    options: [
      'To decouple services via async message passing',
      'To manage database migrations',
      'To serve static files',
      'To monitor server health',
    ],
    correctIndex: 1,
    explanation: 'Message brokers enable asynchronous communication between services, improving resilience and decoupling producers from consumers.',
  ),
  Question(
    id: 10,
    text: 'In 2025, which database type is best suited for highly connected data like social graphs?',
    options: ['Relational (PostgreSQL)', 'Document (MongoDB)', 'Graph (Neo4j)', 'Key-value (Redis)'],
    correctIndex: 2,
    explanation: 'Graph databases like Neo4j store relationships as first-class entities, making traversal of connected data extremely efficient.',
  ),
];

// ── Data Analysis ─────────────────────────────────────────────────────────────
const List<Question> dataAnalysisQuestions = [
  Question(
    id: 1,
    text: 'In pandas, what does df.groupby("category").agg({"sales": "sum"}) return?',
    options: [
      
      'The average sales per category',  
      'All rows where category is not null',
      'A pivot table with counts',
      'The total sales summed for each unique category',
    ],
    correctIndex: 1,
    explanation: 'groupby + agg("sum") splits the DataFrame by category and computes the total sales for each group.',
  ),
  Question(
    id: 2,
    text: 'What is the difference between a left join and an inner join?',
    options: [
      'Left join returns only matching rows; inner join returns all left rows',
      
      'They are identical',
      'Left join is only for SQL; inner join works in pandas',
      'Inner join returns only matching rows; left join returns all left rows plus matches',
    ],
    correctIndex: 1,
    explanation: 'INNER JOIN returns rows with matches in both tables. LEFT JOIN returns all rows from the left table, with NULLs where no match exists.',
  ),
  Question(
    id: 3,
    text: 'Which statistical measure is most resistant to outliers?',
    options: ['Mean', 'Variance', 'Median', 'Standard deviation'],
    correctIndex: 2,
    explanation: 'The median is the middle value and is not affected by extreme outliers, unlike the mean which gets pulled toward them.',
  ),
  Question(
    id: 4,
    text: 'What does a Pearson correlation coefficient of -0.95 indicate?',
    options: [
      'Weak positive relationship',
      'Perfect positive correlation',
      'No relationship',
      'Strong negative linear relationship',
    ],
    correctIndex: 2,
    explanation: 'A value close to -1 indicates a strong negative linear relationship — as one variable increases, the other strongly decreases.',
  ),
  Question(
    id: 5,
    text: 'In data cleaning, what is "imputation"?',
    options: [
      'Filling missing values with estimated or calculated values',
      'Removing duplicate rows',
      'Normalising numeric columns',
      'Encoding categorical variables',
      
    ],
    correctIndex: 1,
    explanation: 'Imputation replaces missing (NaN) values with substitutes like the mean, median, mode, or model-predicted values.',
  ),
  Question(
    id: 6,
    text: 'What is the purpose of normalisation (min-max scaling) in data preprocessing?',
    options: [
      'To remove outliers from the dataset',
      'To rescale features to a [0,1] range for fair model comparison',
      'To encode categorical variables as numbers',
      'To split data into train and test sets',
    ],
    correctIndex: 1,
    explanation: 'Min-max scaling ensures all features contribute equally to distance-based or gradient-based models by putting them on the same scale.',
  ),
  Question(
    id: 7,
    text: 'Which Python library is optimised for fast columnar data operations in 2025, often replacing pandas for large datasets?',
    options: ['NumPy', 'Polars', 'SciPy', 'Statsmodels'],
    correctIndex: 1,
    explanation: 'Polars is a Rust-based DataFrame library with a lazy evaluation engine that outperforms pandas on large datasets.',
  ),
  Question(
    id: 8,
    text: 'What does a box plot\'s "whisker" represent by default in most tools?',
    options: [
      '1.5 × IQR beyond Q1 and Q3',
      'Min and max values',
      'The mean ± 1 standard deviation',    
      'The 10th and 90th percentile',
    ],
    correctIndex: 1,
    explanation: 'By Tukey\'s convention, whiskers extend to 1.5 × IQR from Q1 and Q3. Points beyond are plotted as individual outliers.',
  ),
  Question(
    id: 9,
    text: 'In SQL, what is a window function used for?',
    options: [
      'Filtering rows based on conditions',
      'Joining multiple tables',
      'Creating database views',
      'Performing calculations across a set of rows related to the current row',

    ],
    correctIndex: 1,
    explanation: 'Window functions like ROW_NUMBER(), RANK(), and SUM() OVER() operate on a "window" of rows relative to the current row without collapsing them.',
  ),
  Question(
    id: 10,
    text: 'What is the "curse of dimensionality"?',
    options: [
      'When a model has too many layers',
      'Problems that arise when data has too many features, making analysis sparse and slow',
      'When a database has too many tables',
      'When a chart has too many data points',
    ],
    correctIndex: 1,
    explanation: 'As dimensions (features) increase, data becomes increasingly sparse, distance metrics lose meaning, and models require exponentially more data.',
  ),
];

// ── Full Stack Mobile Development ─────────────────────────────────────────────
const List<Question> mobileDevQuestions = [
  Question(
    id: 1,
    text: 'In Flutter, what is the difference between StatelessWidget and StatefulWidget?',
    options: [
      'StatefulWidget is only for navigation',
      'StatelessWidget uses hooks; StatefulWidget uses providers',
      'StatelessWidget has no mutable state; StatefulWidget can rebuild with setState()',
      'StatelessWidget is faster in all cases',
      
    ],
    correctIndex: 1,
    explanation: 'StatelessWidget is immutable and rebuilds only when its parent changes. StatefulWidget owns a State object that can trigger rebuilds via setState().',
  ),
  Question(
    id: 2,
    text: 'In React Native (2025), what replaces the old Bridge architecture?',
    options: ['Expo Router', 'Fabric + JSI (New Architecture)', 'Metro bundler', 'Hermes engine'],
    correctIndex: 1,
    explanation: 'React Native\'s New Architecture uses JSI (JS Interface) and Fabric renderer to enable synchronous native calls, replacing the async Bridge.',
  ),
  Question(
    id: 3,
    text: 'What is Flutter\'s "widget tree" concept?',
    options: [
      'A file structure for Flutter projects',
      'A hierarchy of UI widgets that Flutter renders into pixels',
      'A list of installed packages',
      'A routing configuration object',
    ],
    correctIndex: 1,
    explanation: 'In Flutter, everything is a widget. The widget tree is the nested hierarchy that describes the UI, which Flutter\'s engine renders to pixels.',
  ),
  Question(
    id: 4,
    text: 'In Flutter Riverpod 2.x, which provider type should you use for async data fetching?',
    options: ['StateProvider', 'Provider', 'FutureProvider or AsyncNotifierProvider', 'ChangeNotifierProvider'],
    correctIndex: 2,
    explanation: 'FutureProvider exposes AsyncValue<T> for async data. In Riverpod 2.x, AsyncNotifierProvider is the preferred code-gen approach.',
  ),
  Question(
    id: 5,
    text: 'What is Expo EAS (Expo Application Services)?',
    options: [
      'A cloud build, submit, and update service for Expo/React Native apps',
      'A UI component library for React Native',
      'A local emulator tool',
      'A state management library',
    ],
    correctIndex: 1,
    explanation: 'EAS provides cloud-based build (EAS Build), app store submission (EAS Submit), and OTA updates (EAS Update) for React Native apps.',
  ),
  Question(
    id: 6,
    text: 'In Flutter, what does const before a widget constructor do?',
    options: [
      'Makes the widget respond to theme changes',
      'Marks the widget as deprecated' 
      'Creates a compile-time constant that Flutter can skip rebuilding',

      'Enables hot reload for that widget',
    ],
    correctIndex: 1,
    explanation: 'const widgets are compile-time constants. Flutter recognises they can never change and skips rebuilding them, improving performance.',
  ),
  Question(
    id: 7,
    text: 'What is the purpose of a "key" in Flutter widgets?',
    options: [
      'To access a widget\'s properties from outside',
      'To help Flutter identify and preserve widget state when the tree changes',
      'To set the widget\'s unique ID in analytics',
      'To pass data between screens',
    ],
    correctIndex: 1,
    explanation: 'Keys help Flutter\'s reconciliation algorithm match widget instances across rebuilds, preserving state when list items reorder or widgets move.',
  ),
  Question(
    id: 8,
    text: 'In React Native, what is the purpose of FlatList over ScrollView for long lists?',
    options: [
      'FlatList lazily renders only visible items, improving memory and performance',
      'FlatList supports horizontal scrolling',
      'FlatList supports nested lists',
      'FlatList works offline',
    ],
    correctIndex: 1,
    explanation: 'FlatList virtualises the list, rendering only the items currently visible on screen instead of mounting all items at once like ScrollView.',
  ),
  Question(
    id: 9,
    text: 'What does "tree shaking" do in mobile app builds?',
    options: [
      'Removes unused widgets from the widget tree at runtime',
      'Eliminates dead code from the bundle to reduce app size',
      'Optimises asset images',
      'Clears the build cache',
    ],
    correctIndex: 1,
    explanation: 'Tree shaking statically analyses import/export graphs and removes code paths that are never reachable, reducing final bundle size.',
  ),
  Question(
    id: 10,
    text: 'In Flutter, which widget should you use to make a layout respond to different screen sizes?',
    options: ['Container', 'SizedBox', 'LayoutBuilder', 'Padding'],
    correctIndex: 2,
    explanation: 'LayoutBuilder provides the parent\'s BoxConstraints so you can build different layouts based on available width and height.',
  ),
];

// ── Cyber Security ────────────────────────────────────────────────────────────
const List<Question> cyberSecurityQuestions = [
  Question(
    id: 1,
    text: 'What type of attack involves injecting malicious SQL into an input field?',
    options: ['XSS', 'CSRF', 'SQL Injection', 'Buffer overflow'],
    correctIndex: 2,
    explanation: 'SQL Injection exploits unsanitised input to manipulate database queries, potentially exposing or deleting data.',
  ),
  Question(
    id: 2,
    text: 'What is the purpose of a CSRF token?',
    options: [
      'To encrypt passwords',
      'To prevent forged cross-site requests by verifying request origin',
      'To hash user sessions',
      'To block brute force attacks',
    ],
    correctIndex: 1,
    explanation: 'A CSRF token is a unique secret tied to a user session. Forms must submit it, so attackers on other sites can\'t forge valid requests.',
  ),
  Question(
    id: 3,
    text: 'What does "zero-trust" security model mean?',
    options: [
      'Never use encryption',
      'Trust no entity by default — verify every request regardless of network location',
      'Only trust internal network traffic',
      'Disable all external access',
    ],
    correctIndex: 1,
    explanation: 'Zero-trust assumes breach and verifies every user, device, and request explicitly rather than trusting anything inside a perimeter.',
  ),
  Question(
    id: 4,
    text: 'Which hashing algorithm is recommended for storing passwords in 2025?',
    options: ['MD5', 'SHA-256', 'bcrypt / Argon2', 'SHA-1'],
    correctIndex: 2,
    explanation: 'bcrypt and Argon2 are slow, salted, and designed specifically for passwords. Fast algorithms like MD5/SHA are unsuitable for passwords.',
  ),
  Question(
    id: 5,
    text: 'What is "privilege escalation" in a security context?',
    options: [
      'Adding admin users to a system',
      'Gaining higher access rights than originally granted',
      'Increasing server compute resources',
      'Escalating a bug report to security team',
    ],
    correctIndex: 1,
    explanation: 'Privilege escalation occurs when an attacker gains elevated permissions (e.g., root/admin) beyond what was authorised.',
  ),
  Question(
    id: 6,
    text: 'What is a "man-in-the-middle" (MITM) attack?',
    options: [
      'Installing malware on a server',
      'Intercepting and potentially altering communication between two parties',
      'Flooding a server with traffic',
      'Guessing a user\'s password',
    ],
    correctIndex: 1,
    explanation: 'In a MITM attack, the attacker secretly positions themselves between two communicating parties to eavesdrop or tamper with data.',
  ),
  Question(
    id: 7,
    text: 'What does the OWASP Top 10 represent?',
    options: [
      'Top 10 fastest web frameworks',
      'The 10 most critical web application security risks',
      'A list of 10 penetration testing tools',
      'The 10 best security certifications',
    ],
    correctIndex: 1,
    explanation: 'OWASP Top 10 is an awareness document listing the most critical security risks to web applications, updated every few years.',
  ),
  Question(
    id: 8,
    text: 'What is "phishing"?',
    options: [
      'Scanning a network for open ports',
      'Deceiving users into revealing credentials via fake communications',
      'Injecting scripts into web pages',
      'Cracking encrypted files',
    ],
    correctIndex: 1,
    explanation: 'Phishing uses deceptive emails, SMS, or websites that impersonate trusted entities to steal credentials or install malware.',
  ),
  Question(
    id: 9,
    text: 'In TLS/HTTPS, what is the purpose of a certificate authority (CA)?',
    options: [
      'To host website files',
      'To issue and vouch for the authenticity of digital certificates',
      'To encrypt database connections',
      'To manage DNS records',
    ],
    correctIndex: 1,
    explanation: 'CAs are trusted third parties that sign certificates, allowing browsers to verify a server\'s identity and establish encrypted connections.',
  ),
  Question(
    id: 10,
    text: 'What is a "denial of service" (DoS) attack?',
    options: [
      'Stealing user data silently',
      'Overwhelming a service with traffic to make it unavailable',
      'Bypassing authentication',
      'Injecting malicious code',
    ],
    correctIndex: 1,
    explanation: 'A DoS attack floods a target with requests or exploits vulnerabilities to exhaust resources, denying legitimate users access.',
  ),
];
