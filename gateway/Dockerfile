FROM node:24-alpine
WORKDIR /app
COPY package.json simulate.js ./
COPY src ./src
RUN mkdir /data && chown node /data
USER node
ENV NODE_ENV=production HOST=0.0.0.0 DATA_FOLDER=/data
EXPOSE 4000
CMD ["node", "src/index.js"]
