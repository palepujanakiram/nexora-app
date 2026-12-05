# Serves the pre-built Flutter web output from CI (`public/`).
# Build context is this directory only — see .github/workflows/ci.yml.
FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY public/ /usr/share/nginx/html/
EXPOSE 8080
