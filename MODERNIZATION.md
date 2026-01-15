# Skiff Apps Modernization Guide

This document outlines the modernization process for the Skiff Apps monorepo, focusing on getting the UI running and updating critical dependencies.

## Table of Contents

1. [Quick Start](#quick-start)
2. [Modernization Phases](#modernization-phases)
3. [Breaking Changes & Migration](#breaking-changes--migration)
4. [Troubleshooting](#troubleshooting)
5. [Manual Steps Required](#manual-steps-required)

---

## Quick Start

### Prerequisites

- Node.js v20+ (v22.21.1 recommended)
- Yarn 4.0.1 (will be set by script)
- Git

### Run Modernization Script

```bash
# Make script executable
chmod +x modernize.sh

# Run all phases
./modernize.sh all

# Or run specific phases
./modernize.sh phase1  # Setup and install only
./modernize.sh phase2  # React 18 upgrade only
./modernize.sh phase3  # TipTap updates only
./modernize.sh phase4  # Security updates only

# Check current versions
./modernize.sh status
```

### Start Development Server

After modernization completes:

```bash
# Start email app
yarn dev

# Or start specific workspace
yarn workspace skemail-web dev

# Open in browser
# http://localhost:4200/mail/inbox
```

---

## Modernization Phases

### Phase 1: Setup and Install Dependencies

**What it does:**
- Ensures Yarn 4.0.1 is installed
- Installs all workspace dependencies
- Builds shared libraries

**Expected time:** 5-10 minutes (depending on network)

**Key commands:**
```bash
yarn set version 4.0.1
yarn install
yarn build:lib
```

**Potential issues:**
- Network/proxy authentication errors
- Peer dependency warnings (usually safe to ignore)

### Phase 2: React 18 Upgrade

**What it does:**
- Updates React from 17.0.2 → 18.2.0
- Updates React DOM from 17.0.9 → 18.2.0
- Updates @types/react to 18.2.0
- Updates testing-library/react to 13.4.0

**Breaking changes:**
- ReactDOM.render → ReactDOM.createRoot
- ReactDOM.hydrate → hydrateRoot
- Automatic batching (usually beneficial)
- Stricter TypeScript types

**Manual steps required:**
See [Breaking Changes & Migration](#breaking-changes--migration) section

### Phase 3: TipTap Updates

**What it does:**
- Updates all @tiptap packages from beta (2.0.0-beta.x) → stable (2.1.0+)
- Updates 18+ TipTap extension packages

**Expected benefits:**
- Bug fixes from stable releases
- Better TypeScript support
- Performance improvements

**Potential issues:**
- Minor API changes in extensions
- Check TipTap changelog if editor breaks

### Phase 4: Security Updates

**What it does:**
- axios: 0.27.2 → 1.6.0+ (security fixes)
- dompurify: 2.3.10 → 3.0.0+ (XSS protection updates)
- semver: 7.5.2 → 7.5.4+ (security patches)

**Breaking changes:**
- axios v1 has minor API changes (mostly compatible)
- dompurify v3 has stricter defaults (usually safer)

---

## Breaking Changes & Migration

### React 18 Migration

#### 1. Update index.tsx (skemail-web)

**Before (React 17):**
```tsx
// skemail-web/src/index.tsx
import ReactDOM from 'react-dom';

ReactDOM.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
  document.getElementById('root')
);
```

**After (React 18):**
```tsx
// skemail-web/src/index.tsx
import { createRoot } from 'react-dom/client';

const container = document.getElementById('root');
const root = createRoot(container!);

root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
```

#### 2. Update calendar-web if needed

Apply same changes to `calendar-web/src/index.tsx`

#### 3. Update Test Setup

**Before:**
```tsx
import { render } from '@testing-library/react';

render(<Component />);
```

**After:**
```tsx
// No changes needed! @testing-library/react v13+ handles React 18 automatically
import { render } from '@testing-library/react';

render(<Component />);
```

#### 4. Handle TypeScript Errors

React 18 has stricter types. Common fixes:

```tsx
// Fix: React.FC no longer includes children by default
// Before
const MyComponent: React.FC = ({ children }) => { ... }

// After
const MyComponent: React.FC<{ children?: React.ReactNode }> = ({ children }) => { ... }
```

### Axios v1 Migration

Most code should work without changes. If you see errors:

**Breaking change - response.data is now typed:**
```tsx
// Before (Axios 0.x)
const data = response.data; // any

// After (Axios 1.x)
const data = response.data; // properly typed
```

**Breaking change - default timeout:**
```tsx
// Axios 1.x has no default timeout (was 0 in 0.x)
// Explicitly set if needed:
axios.create({
  timeout: 5000
})
```

### DOMPurify v3 Migration

DOMPurify v3 is stricter by default:

```tsx
// If you see content being sanitized too aggressively:
import DOMPurify from 'dompurify';

// Add specific allowed tags/attributes
DOMPurify.sanitize(html, {
  ALLOWED_TAGS: ['b', 'i', 'em', 'strong', 'a'],
  ALLOWED_ATTR: ['href']
});
```

---

## Troubleshooting

### Issue: Yarn install fails with proxy errors

**Symptom:**
```
RequestError: tunneling socket could not be established, statusCode=401
```

**Solution:**
```bash
# Try with increased timeout
yarn install --network-timeout 100000

# Or check proxy settings
yarn config get httpProxy
yarn config get httpsProxy
```

### Issue: peer dependency warnings

**Symptom:**
```
YN0002: │ package@npm:x.x.x doesn't provide peer-dependency
```

**Solution:**
These are usually safe to ignore in a monorepo. The warnings appear because of the workspace structure. If the app runs, you're fine.

To suppress:
```bash
yarn install --ignore-peer-dependencies
```

### Issue: Build errors after React 18 upgrade

**Symptom:**
```
Property 'children' does not exist on type 'Props'
```

**Solution:**
Add children to component props:
```tsx
interface Props {
  children?: React.ReactNode;
  // ... other props
}
```

### Issue: TipTap editor not rendering

**Symptom:**
Editor shows blank or errors in console

**Solution:**
Check TipTap changelog for breaking changes:
```bash
# Revert to beta if needed
yarn add @tiptap/core@2.0.0-beta.174
```

Or check your editor configuration for deprecated options.

### Issue: Tests failing after updates

**Symptom:**
```
Warning: ReactDOM.render is no longer supported in React 18
```

**Solution:**
Update test setup to use React 18 testing APIs. Most @testing-library/react tests should work automatically if using v13+.

---

## Manual Steps Required

After running the modernization script, you MUST manually update these files:

### 1. Update skemail-web/src/index.tsx

Location: `/skemail-web/src/index.tsx`

Replace:
```tsx
ReactDOM.render(<App />, document.getElementById('root'))
```

With:
```tsx
import { createRoot } from 'react-dom/client';
const root = createRoot(document.getElementById('root')!);
root.render(<App />);
```

### 2. Update calendar-web/src/index.tsx (if exists)

Apply same React 18 changes as above.

### 3. Update any custom SSR hydration

If you have server-side rendering:

Replace:
```tsx
ReactDOM.hydrate(<App />, container)
```

With:
```tsx
import { hydrateRoot } from 'react-dom/client';
hydrateRoot(container, <App />);
```

### 4. Review and test editor functionality

The TipTap editor updates may require testing:

1. Open the email composer
2. Test formatting buttons (bold, italic, etc.)
3. Test lists and links
4. Test image insertion
5. Test undo/redo

### 5. Run full test suite

```bash
# Test all workspaces
yarn test

# Or test specific workspace
yarn workspace skemail-web test
```

### 6. Check TypeScript compilation

```bash
# Check types in all workspaces
yarn tsc --noEmit

# Or specific workspace
yarn workspace skemail-web tsc --noEmit
```

---

## Verification Checklist

After modernization, verify these work:

- [ ] `yarn install` completes without errors
- [ ] `yarn build:lib` builds all libraries
- [ ] `yarn dev` starts development server
- [ ] Email inbox loads at http://localhost:4200/mail/inbox
- [ ] Email composer opens and works
- [ ] Text formatting works in editor
- [ ] Settings page loads
- [ ] No console errors in browser
- [ ] `yarn test` passes (or shows expected failures)
- [ ] `yarn build` creates production build

---

## Additional Resources

### React 18 Migration Guide
https://react.dev/blog/2022/03/08/react-18-upgrade-guide

### TipTap Documentation
https://tiptap.dev/docs/editor/introduction

### Axios v1 Migration Guide
https://axios-http.com/docs/migrating

### Yarn 4 Documentation
https://yarnpkg.com/getting-started/migration

---

## Rollback Instructions

If something goes wrong, you can rollback:

```bash
# Restore from backup
BACKUP_DIR=$(ls -td backup_* | head -1)
cp $BACKUP_DIR/package.json .
cp $BACKUP_DIR/yarn.lock .

# Reinstall old dependencies
yarn install

# Rebuild libraries
yarn build:lib
```

---

## Getting Help

If you encounter issues:

1. Check the [Troubleshooting](#troubleshooting) section
2. Review error messages carefully
3. Check backup files in `backup_YYYYMMDD_HHMMSS/`
4. Restore from backup if needed
5. Run specific phases one at a time

---

## Summary of Changes

**Dependencies Updated:**
- React: 17.0.2 → 18.2.0
- @tiptap/*: 2.0.0-beta.x → 2.1.0+
- axios: 0.27.2 → 1.6.0+
- dompurify: 2.3.10 → 3.0.0+

**Code Changes Required:**
- Update ReactDOM.render to createRoot (manual)
- Update component types for React 18 (as needed)
- Test TipTap editor functionality

**Expected Benefits:**
- Security patches for axios, dompurify
- React 18 performance improvements
- Stable TipTap releases
- Better TypeScript support
- Faster development experience

**Expected Time:**
- Script runtime: 10-15 minutes
- Manual code updates: 15-30 minutes
- Testing and verification: 30-60 minutes
- **Total: 1-2 hours**
