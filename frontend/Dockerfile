# Use Nginx to serve static files
FROM nginx:alpine

# Copy frontend files to Nginx folder
COPY index.html /usr/share/nginx/html/index.html
COPY app.js /usr/share/nginx/html/app.js

# Expose HTTP port
EXPOSE 80
