FROM node:22-alpine
WORKDIR /srv/api
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund && mkdir -p /data/reports && chown node:node /data/reports
COPY *.mjs ./
USER node
ENV HOST=0.0.0.0 PORT=3210 REPORT_DIR=/data/reports
CMD ["node","server.mjs"]
