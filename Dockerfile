# Example application: replace it with the build of your project.
# The deployment only expects an HTTP server listening on port 8080.
FROM nginxinc/nginx-unprivileged:stable-alpine

COPY public /usr/share/nginx/html

EXPOSE 8080
