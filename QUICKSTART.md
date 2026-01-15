# Quick Start Guide - Skiff Apps

Get the Skiff UI running in 3 steps:

## Prerequisites

- Node.js v20+ installed
- Terminal access
- Internet connection

## Step 1: Run Modernization Script

```bash
# Make script executable
chmod +x modernize.sh

# Run all modernization phases
./modernize.sh all
```

This will:
- Install dependencies
- Build shared libraries
- Update React to v18
- Update TipTap editor
- Apply security patches

**Time:** ~10-15 minutes

## Step 2: Update React 18 API

Open `skemail-web/src/index.tsx` and update the ReactDOM API:

**Replace this:**
```tsx
import ReactDOM from 'react-dom';

ReactDOM.render(
  <App />,
  document.getElementById('root')
);
```

**With this:**
```tsx
import { createRoot } from 'react-dom/client';

const container = document.getElementById('root');
const root = createRoot(container!);

root.render(<App />);
```

**Time:** ~5 minutes

## Step 3: Start Development Server

```bash
yarn dev
```

Open your browser to:
```
http://localhost:4200/mail/inbox
```

You should see the Skiff email UI with mock data!

---

## Common Commands

```bash
# Start development server
yarn dev

# Build production bundle
yarn workspace skemail-web build

# Run tests
yarn workspace skemail-web test

# Check TypeScript errors
yarn workspace skemail-web tsc --noEmit

# Build libraries (needed after changes to libs/)
yarn build:lib

# Start calendar app
yarn workspace calendar-web dev
```

---

## Troubleshooting

### "Module not found" errors
```bash
# Rebuild libraries
yarn build:lib

# Restart dev server
yarn dev
```

### Proxy/network errors during install
```bash
# Increase timeout
yarn install --network-timeout 100000
```

### React errors in browser console
Make sure you updated `index.tsx` to use `createRoot` (Step 2)

### Port 4200 already in use
```bash
# Kill the process using the port
lsof -ti:4200 | xargs kill -9

# Or use different port
PORT=3000 yarn dev
```

---

## What You Get

After setup, you'll have access to:

- **Email App**: Full email interface with mock data
  - Inbox, sent, drafts, trash
  - Email composer with rich text editor
  - Search and filters
  - Settings panel

- **Calendar App**: Calendar interface (run separately)
  ```bash
  yarn workspace calendar-web dev
  ```

- **Mock Data**: No backend needed for development
  - All data is mocked locally
  - Perfect for UI development and testing

---

## Project Structure

```
skiff-apps/
├── skemail-web/          # Email application
│   └── src/
│       └── index.tsx     # Entry point (update this!)
├── calendar-web/         # Calendar application
├── libs/                 # Shared libraries
│   ├── skiff-utils/
│   ├── skiff-crypto/
│   ├── skiff-graphql/
│   └── skiff-front-utils/
├── modernize.sh          # Modernization script
├── MODERNIZATION.md      # Full migration guide
└── package.json          # Root workspace config
```

---

## Next Steps

1. Explore the codebase
2. Make UI changes
3. Test your changes
4. Read MODERNIZATION.md for detailed info
5. Check out the original README.md

---

## Need Help?

- **Full documentation**: See `MODERNIZATION.md`
- **Rollback**: Backups in `backup_YYYYMMDD_HHMMSS/`
- **Original README**: See `README.md`

Happy coding! 🚀
