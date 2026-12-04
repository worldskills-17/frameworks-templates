# React + Vite

Competition template: React 19.3 with Vite 8, Tailwind CSS 4.3 and ESLint 10 (flat config).
The Docker build uses `node:26` and nginx serves the built app at the domain root (deep links
fall back to `index.html`). Local development needs Node 20.19+ or 22.12+.

Libraries included (installed, not wired in): React Router 7 (`react-router-dom`), Redux Toolkit 2
with React Redux 9, React Hook Form 7 with `@hookform/resolvers` 7 and Zod 4, axios, socket.io-client 4,
Laravel Echo 2 with pusher-js 8, Framer Motion 14, react-icons 5, date-fns 4, clsx, tailwind-merge
and react-toast.

`@hookform/resolvers` 7 (from 5): the Zod resolver is unchanged (`import { zodResolver } from
'@hookform/resolvers/zod'`); only the Effect resolver (now Effect 4) and the TypeBox resolver (now
`typebox` 1) changed.

- `npm run dev` - development server with hot reload
- `npm run build` - production build into `dist/`
- `npm run lint` - ESLint

## Expanding the ESLint configuration

If you are developing a production application, we recommend using TypeScript with type-aware lint rules enabled. Check out the [TS template](https://github.com/vitejs/vite/tree/main/packages/create-vite/template-react-ts) for information on how to integrate TypeScript and [`typescript-eslint`](https://typescript-eslint.io) in your project.
