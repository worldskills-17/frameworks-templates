# Vanilla Project Template

A minimal template for HTML, CSS and JavaScript projects without frameworks. Static files served by nginx
(`nginx:alpine`); unknown paths fall back to `index.html`.

Every file in the repository is served at the module site except those listed in `.dockerignore` (`.git`, the
workflow, `Dockerfile`, `.npmrc`, this README).

## How to Use
1. Edit index.html as your starting point
2. Add styles in styles.css or create additional CSS files
3. Add JavaScript in scripts.js or create additional JS files
4. Push to trigger automatic build and deployment
