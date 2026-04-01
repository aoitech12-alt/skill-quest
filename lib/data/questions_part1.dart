import '../models/question.dart';

// ── UI/UX Design ──────────────────────────────────────────────────────────────
const List<Question> uiUxQuestions = [
  Question(
    id: 1,
    text: 'Which design principle ensures that similar elements look similar across an interface?',
    options: ['Proximity', 'Consistency', 'Contrast', 'Alignment'],
    correctIndex: 1,
    explanation: 'Consistency ensures users can predict behaviour by keeping similar elements visually and functionally uniform.',
  ),
  Question(
    id: 2,
    text: 'What is the primary purpose of a wireframe in the design process?',
    options: [
      'To finalize colour palettes',
      'To write front-end code',
      'To conduct user testing',
      'To outline layout and structure without visual detail',
    ],
    correctIndex: 1,
    explanation: 'Wireframes are low-fidelity blueprints that focus on layout and content hierarchy before visual design begins.',
  ),
  Question(
    id: 3,
    text: 'In Material Design 3 (2025), which component is recommended for primary navigation on mobile?',
    options: ['Navigation Drawer', 'Navigation Bar (bottom)', 'Tab Bar', 'Floating Action Button'],
    correctIndex: 1,
    explanation: 'Material 3 recommends the Navigation Bar at the bottom for up to 5 primary destinations on mobile.',
  ),
  Question(
    id: 4,
    text: 'What does WCAG 2.2 AA require for normal text contrast ratio?',
    options: ['3:1', '2:1', '7:1', '4.5:1'],
    correctIndex: 1,
    explanation: 'WCAG 2.2 AA requires a minimum contrast ratio of 4.5:1 for normal-sized text to ensure readability.',
  ),
  Question(
    id: 5,
    text: 'Which UX research method is best for observing real behaviour rather than self-reported behaviour?',
    options: ['Interviews', 'Usability testing with think-aloud','Focus groups' , 'surveys'],
    correctIndex: 2,
    explanation: 'Usability testing with think-aloud captures what users actually do rather than what they say they do.',
  ),
  Question(
    id: 6,
    text: 'What is "affordance" in UI design?',
    options: [
      'The cost of a design system',
       'A visual cue that signals how an element can be used',
      'A method for A/B testing',
      'The speed of a prototype tool',

    ],
    correctIndex: 1,
    explanation: 'Affordance is a property—real or perceived—that signals how an object or UI element should be interacted with.',
  ),
  Question(
    id: 7,
    text: 'In Figma (2025), what feature allows multiple designers to edit a file simultaneously?',
    options: ['Version history', 'Auto layout', 'Multiplayer / Live collaboration', 'Dev Mode'],
    correctIndex: 2,
    explanation: 'Figma\'s multiplayer feature enables real-time simultaneous editing by multiple team members.',
  ),
  Question(
    id: 8,
    text: 'What is the "F-pattern" in UX?',
    options: [
      'A navigation pattern shaped like the letter F',
      'A Figma shortcut',
      'A framework for form design',
      'A reading pattern where users scan in an F-shaped path',

    ],
    correctIndex: 1,
    explanation: 'Eye-tracking studies show users often scan web pages in an F-shaped pattern, reading across the top then scanning down the left.',
  ),
  Question(
    id: 9,
    text: 'Which design token concept in 2025 design systems separates raw values from semantic roles?',
    options: ['Style guides', 'Primitive vs semantic tokens', 'Colour modes', 'Component libraries'],
    correctIndex: 1,
    explanation: 'Primitive tokens hold raw values (e.g. #6200EA) while semantic tokens reference them by purpose (e.g. color-primary), enabling easy theming.',
  ),
  Question(
    id: 10,
    text: 'What principle does Fitts\'s Law describe?',
    options: [
      
      'Interfaces should use no more than 7 items',
      'Users read left to right',
      'Time to acquire a target depends on its size and distance',
      'Users form habits after 21 days',
    ],
    correctIndex: 1,
    explanation: 'Fitts\'s Law states that the time to reach a target is a function of the target\'s size and the distance to it — bigger and closer = faster.',
  ),
];

// ── Frontend Web Development ──────────────────────────────────────────────────
const List<Question> frontendQuestions = [
  Question(
    id: 1,
    text: 'Which CSS feature introduced in 2023–2024 allows container-based responsive design without media queries on the viewport?',
    options: ['CSS Grid subgrid', 'Container queries (@container)', 'CSS Layers (@layer)', 'Cascade layers'],
    correctIndex: 1,
    explanation: 'Container queries let components respond to their parent container\'s size, enabling truly reusable responsive components.',
  ),
  Question(
    id: 2,
    text: 'In React 19 (2025), what replaces the need for useEffect + useState for data fetching in many cases?',
    options: ['Redux Toolkit', 'use() hook with Suspense', 'useQuery hook', 'Context API'],
    correctIndex: 1,
    explanation: 'React 19\'s use() hook can unwrap Promises inside render, paired with Suspense for clean async data fetching.',
  ),
  Question(
    id: 3,
    text: 'What is the main advantage of using CSS :has() selector?',
    options: [
      'It selects all child elements',
      'It replaces media queries',
      'It allows styling a parent based on its children',
      'It only works in Firefox',
    ],
    correctIndex: 1,
    explanation: ':has() is a "parent selector" — it styles an element if it contains a matching descendant, finally solving a long-standing CSS limitation.',
  ),
  Question(
    id: 4,
    text: 'Which bundler is known for near-instant dev server start times due to native ES modules and on-demand compilation?',
    options: ['Webpack 5', 'Rollup', 'Vite', 'Parcel 2'],
    correctIndex: 2,
    explanation: 'Vite uses native ES modules in development to skip bundling entirely, resulting in extremely fast server start and HMR.',
  ),
  Question(
    id: 5,
    text: 'What does the TypeScript "satisfies" operator (introduced in TS 4.9) do?',
    options: [
      'Marks a type as optional',
      'Casts a value to a type unsafely',
      'Declares a variable as readonly',
     'Validates a value matches a type while preserving the narrowest inferred type',
    ],
    correctIndex: 1,
    explanation: '"satisfies" checks type compatibility without widening the type, giving you type safety AND precise autocomplete.',
  ),
  Question(
    id: 6,
    text: 'In Next.js 14+ App Router, what is the default rendering strategy for components?',
    options: ['Client-side rendering', 'Server Components (RSC)', 'Static generation only', 'Incremental Static Regeneration'],
    correctIndex: 1,
    explanation: 'Next.js App Router defaults every component to a React Server Component, which renders on the server and sends zero JS to the client.',
  ),
  Question(
    id: 7,
    text: 'What is "hydration" in the context of SSR web apps?',
    options: [
      'Caching API responses',
      'Loading fonts asynchronously',
      'Compressing images for the web',
      'Attaching JS event listeners to server-rendered HTML on the client',
    ],
    correctIndex: 1,
    explanation: 'Hydration is the process where the browser\'s JS "activates" the static HTML sent from the server by attaching event handlers and state.',
  ),
  Question(
    id: 8,
    text: 'Which CSS property enables smooth, hardware-accelerated page transitions in the View Transitions API?',
    options: ['transition: all', 'view-transition-name', 'animation-timeline', 'scroll-behavior'],
    correctIndex: 1,
    explanation: 'view-transition-name assigns a named transition context to an element, enabling the View Transitions API to animate between states.',
  ),
  Question(
    id: 9,
    text: 'What is the purpose of a "barrel file" (index.ts) in a TypeScript project?',
    options: [
      'To bundle the app for production',
      'To configure TypeScript compiler options',
      'To re-export multiple modules from a single entry point',
      'To define global types',
    ],
    correctIndex: 1,
    explanation: 'Barrel files aggregate and re-export from a folder, simplifying imports to one clean path instead of deep relative paths.',
  ),
  Question(
    id: 10,
    text: 'In 2025 web performance, what does INP (Interaction to Next Paint) measure?',
    options: [
      
      'Total blocking time of scripts',
      'Cumulative layout shift score',
      'Time from navigation to first painted pixel',
      'Responsiveness of all user interactions throughout a page\'s lifetime',
    ],
    correctIndex: 1,
    explanation: 'INP replaced FID as a Core Web Vital in 2024 and measures the latency of all click/tap/keyboard interactions on a page.',
  ),
];
