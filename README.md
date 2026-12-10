# WorldSkills UK Competition Templates

Pre-configured framework templates for offline competition environments. Every template is a folder at the root of
this repository; the competition server imports the ones selected at set-up into its Gitea (`frameworks/<template>`)
and competitors create their module repositories from them.

Versions as of December 2026 (the latest stable releases; each template's own README gives its details).

## Templates

The database engines each template is offered with are set in the competition server's framework registry
(`config/frameworks.json`, `supported_dbs`); the template carries the drivers for each of them, so they are in the
offline package mirrors.

### Frontend
- **react** - React 19.3 with Vite 8.4, Tailwind 4.3, ESLint 10 (Node 26)
- **vuejs** - Vue 3.5 with Vite 8.4, Vue Router 5.6, Pinia 4.1, Tailwind 4.3, Vitest 5.1 (Node 26)
- **svelte** - SvelteKit 3.4 (Svelte 5.60) with the static adapter, Vite 8.4, Tailwind 4.3, Vitest 5.1 (Node 26)
- **angular** - Angular 22.3 (zoneless, standalone, TypeScript 6.0), Tailwind 4.3, Vitest 5.1 (Node 26)
- **nextjs** - Next.js 16.5 (React 19.3, App Router), Tailwind 4.3; no database, MySQL or PostgreSQL (mysql2, pg)
- **nuxtjs** - Nuxt 4.7 (Vue 3.5), Tailwind 4.3; no database, MySQL or PostgreSQL (mysql2, pg)
- **vanilla** - Plain HTML/CSS/JavaScript served by nginx

### Backend (Node.js 26)
- **expressjs** - Express 5.3; no database, MySQL, PostgreSQL or MongoDB (mysql2, pg, mongodb)
- **express-prisma** - Express 5.3 with Prisma 7.10; MySQL or PostgreSQL (driver adapter from `DATABASE_URL`)
- **express-mongo** - Express 5.3 with the MongoDB driver 7.9
- **nestjs** - NestJS 12.6 (TypeScript 6.0); no database, MySQL or PostgreSQL (mysql2, pg)
- **nestjs-prisma** - NestJS 12.6 with Prisma 7.10; MySQL or PostgreSQL
- **nextjs-prisma** - Next.js 16.5 (App Router) with Prisma 7.10; MySQL or PostgreSQL

The three Prisma templates hold Prisma's schema engine in an early image step (it is not an npm package): a
competitor's package change still builds offline as long as the Prisma version stays the template's.

### Backend (PHP 8.5)
- **php** - Plain PHP with Apache; MySQL or PostgreSQL (pdo_mysql, pdo_pgsql)
- **laravel** - Laravel 13.45 with Passport API auth and roles (spatie/laravel-permission 8.5) ready to use; MySQL or
  PostgreSQL
- **codeigniter** - CodeIgniter 4.7.6; MySQL or PostgreSQL (the driver follows the engine when the container starts)
- **yii** - Yii 2.0.55; MySQL or PostgreSQL (`config/db.php` builds the address from the engine)

### Other languages
- **django** - Django 6.1 on gunicorn (Python 3.15); no database, MySQL or PostgreSQL; migrations applied at start
- **fastapi** - FastAPI 0.165 on uvicorn 0.55 (Python 3.15), SQLAlchemy 2.1; no database, MySQL or PostgreSQL
- **flask** - Flask 3.1 on gunicorn 27 (Python 3.15), pages in Jinja templates, SQLAlchemy 2.1; no database, MySQL or
  PostgreSQL
- **go** - Gin 1.12 web application (Go 1.27), dependencies vendored (builds offline); no database, MySQL or PostgreSQL
- **vanilla-go** - Go 1.27 standard library only (`net/http`), no dependencies
- **spring-boot** - Spring Boot 4.2 (Java 25, Maven 3.10); no database, MySQL or PostgreSQL

### Mixed stack
- **vanilla-php-node** - Static HTML/CSS/JS + raw PHP 8.5 + raw Node 26 in one container. For modules made of small
  independent tasks (one folder per task) where each backend task may be solved in either raw PHP or raw Node - mixing
  stacks between tasks in the same repo. Node servers auto-start with per-task port injection (hardcoded ports
  overridden); PHP runs via mod_php with .htaccess router support. No database, MySQL, PostgreSQL or MongoDB (the PHP
  extensions and the Node drivers are in the image).

## Features

All templates include:
- A Dockerfile, built by the competition server's Gitea Actions (`.github/workflows/docker-ci.yml`) on every push
- Builds through the server's offline mirrors: npm (Verdaccio), Composer (Packeton), PyPI (devpi), Maven (Nexus);
  Go builds from `vendor/` only
- The Composer templates ask the mirror for every locked package first (a mirror that has not seen a package refuses
  its archive until then) and trust the server's certificate (the mirror hands out archives under its https name)
- The database settings from the module's own build settings at build time (Gitea Actions variables; the passwords
  are secrets) and the server's variables at run time
  (`DATABASE_URL`, `DB_*`, `PG*`, `MONGO_*`)
- A marking copy (`WS_MARKING=1`) is served as restored: nothing is migrated or seeded
- Production-ready nginx configuration (frontend templates)

## Usage

Clone an individual template:
```bash
git clone https://github.com/worldskills-17/frameworks-templates.git
cd frameworks-templates/react
```

On a competition server the templates are imported by the set-up (`scripts/gitea/import-framework.sh`) and again from
the Control (Frameworks & packages, Rebuild Framework); nothing is run by hand.

## Branches

`main` holds the templates every v2 server imports. The set the 2026 Nationals ran on is kept as the branch
`main-backup-2026-12-03` and the tag `v1-final-2026-12-03`.
