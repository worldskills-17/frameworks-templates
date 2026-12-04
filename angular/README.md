# AngularBase

This project was generated using [Angular CLI](https://github.com/angular/angular-cli) and is on Angular 22.3, with Tailwind CSS 4 (configured in `src/styles.css` via `@import 'tailwindcss';` and the PostCSS plugin in `.postcssrc.json`).

Versions: Angular 22.3 (CLI and `@angular/build` 22.3), TypeScript 6.0 (the newest version Angular 22 accepts; TypeScript 7 is not supported yet), RxJS 7.8, Vitest 5 with jsdom 31, Tailwind CSS 4.3. The Docker build uses `node:26`; Angular 22 needs Node.js 22.22, 24.15 or 26.

## Development server

To start a local development server, run:

```bash
ng serve
```

Once the server is running, open your browser and navigate to `http://localhost:4200/`. The application will automatically reload whenever you modify any of the source files.

## Change detection

The project uses the Angular 22 defaults: zoneless change detection (no `zone.js`) and `OnPush` for components that do not set `changeDetection`. Keep component state in signals (`signal()`, `computed()`, `resource()`) or use the `async` pipe so the view updates; plain field assignments inside callbacks such as `subscribe()` or `setTimeout()` do not trigger a re-render on their own.

## Code scaffolding

Angular CLI includes powerful code scaffolding tools. To generate a new component, run:

```bash
ng generate component component-name
```

For a complete list of available schematics (such as `components`, `directives`, or `pipes`), run:

```bash
ng generate --help
```

## Building

To build the project run:

```bash
ng build
```

This will compile your project and store the build artifacts in the `dist/` directory. By default, the production build optimizes your application for performance and speed.

## Running unit tests

To execute unit tests with the [Vitest](https://vitest.dev/) test runner, use the following command:

```bash
ng test
```

Tests run headless in jsdom; no browser is required. Use `ng test --watch=false` for a single run.

## Running end-to-end tests

For end-to-end (e2e) testing, run:

```bash
ng e2e
```

Angular CLI does not come with an end-to-end testing framework by default. You can choose one that suits your needs.

## Additional Resources

For more information on using the Angular CLI, including detailed command references, visit the [Angular CLI Overview and Command Reference](https://angular.dev/tools/cli) page.
