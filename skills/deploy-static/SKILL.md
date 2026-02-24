---
name: deploy-static
description: Build and deploy a static site or Next.js app to Netlify with standard naming
disable-model-invocation: true
---

# Deploy Static Site

Deploy a project to Netlify following workspace conventions from AGENTS.md.

## Arguments

- `project` (required): Project directory name or path under ~/projects/
- `--prod`: Deploy to production (default is draft/preview deploy)

## Steps

### 1. Detect Build Tool

Check the project for build configuration:
- `package.json` with `build` script → `npm run build`
- `next.config.*` → Next.js project, output dir is `.next` or `out`
- `index.html` in root → Static, no build needed
- `vite.config.*` → Vite project, output dir is `dist`

### 2. Build

Run the detected build command. If it fails, report the error and stop.

### 3. Detect Output Directory

- Next.js with `output: 'export'` → `out/`
- Next.js without export → use Netlify Next.js plugin
- Vite → `dist/`
- Static → project root

### 4. Deploy via Netlify

Use the Netlify MCP `deploy-site` operation:
- `deployDirectory`: absolute path to the build output
- `siteId`: check if project has a `.netlify/state.json` with existing site ID

If no existing site, ask the user before creating a new one.

### 5. Naming Convention

From AGENTS.md: "Name sites with short, memorable slugs."
- Use the project directory name as the base
- Lowercase, hyphenated: `hachiko-fortunes`, `nomnom`, `prime`
- No random suffixes unless the name is taken

### 6. Report

Output:
- Deploy URL (draft or production)
- Site name
- Build time
- Any warnings from the build step
