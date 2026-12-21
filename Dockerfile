# Imagen base versionada de Nginx con Alpine Linux.
FROM nginx:1.28.0-alpine
# Copia únicamente recursos estáticos; no incluye evidencias ni credenciales.
COPY web/ /usr/share/nginx/html/
EXPOSE 80
