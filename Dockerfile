# Stage 1: build
FROM node:18-alpine AS build
WORKDIR /app
# copy package files first (for caching)
COPY package.json package-lock.json* yarn.lock* ./
# install
RUN npm ci --production --silent || npm install --silent
# copy source
COPY . .
# build the react app (adjust if you use yarn)
RUN npm run build

# Stage 2: serve with nginx
FROM nginx:stable-alpine
# remove default nginx html
RUN rm -rf /usr/share/nginx/html/*
# copy custom nginx config
COPY nginx.conf /etc/nginx/conf.d/default.conf
# copy build
COPY --from=build /app/build /usr/share/nginx/html
# expose port
EXPOSE 80
# run nginx in foreground
CMD ["nginx", "-g", "daemon off;"]
