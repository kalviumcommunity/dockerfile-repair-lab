# Dockerfile Repair Lab - Debugging Notes

## 1. Initial Build Failure

I first ran:

docker build -t app:broken .

The first failure was caused by an invalid base image:

FROM node:notfound

Docker could not find the `node:notfound` image.

Break family: Base Image

Fix:

FROM node:22-alpine


## 2. WORKDIR and Layer Ordering

The original Dockerfile had:

COPY . .
WORKDIR /wrong

The working directory was incorrect, and the layer order was not optimized.

Fix:

WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .

This sets the correct working directory and improves Docker layer caching.

Break family: WORKDIR / Paths


## 3. Dependency Installation

The original Dockerfile contained:

RUN npm install package-lock.json

This was an incorrect dependency installation command.

Fix:

COPY package*.json ./
RUN npm ci

`npm ci` installs dependencies using the existing package-lock.json file.

Break family: Dependencies


## 4. Missing Folder

The original Dockerfile contained:

COPY missing-folder ./missing-folder

The `missing-folder` directory did not exist in the project.

Fix:

The invalid COPY instruction was removed.

Break family: Build Context


## 5. .dockerignore Problem

The original `.dockerignore` contained:

node_modules
src
.env

The `src` directory was incorrectly excluded from the Docker build context.

The application required:

const routes = require('./src/routes');

This caused the container to fail with:

Error: Cannot find module './src/routes'

Fix:

The `.dockerignore` file was changed to:

node_modules
.env

This allowed the `src` directory to be included in the Docker image.

Break family: Build Context / Paths


## 6. Startup Command

The original Dockerfile contained:

CMD ["npm", "run", "production"]

However, package.json only contained the `start` script:

"scripts": {
  "start": "node app.js"
}

There was no `production` script.

Fix:

CMD ["npm", "start"]

Break family: Startup Command


## 7. Final Dockerfile

FROM node:22-alpine

WORKDIR /app

COPY package*.json ./

RUN npm ci

COPY . .

EXPOSE 8080

CMD ["npm", "start"]


## 8. Validation

The repaired image was built using:

docker build -t app:fixed .

The container was run using:

docker run -p 8080:8080 --name dockerfile-lab-fixed app:fixed

The application was tested at:

http://localhost:8080

The container started successfully and the application was accessible.


## 9. Optimization

The Dockerfile was optimized by:

- Using the lightweight node:22-alpine base image.
- Setting WORKDIR before copying files.
- Copying package.json and package-lock.json before application source.
- Using npm ci for reproducible dependency installation.
- Using .dockerignore to exclude unnecessary files.
- Ordering layers so dependency installation can be cached when source files change.


## 10. Final Result

The broken Dockerfile was repaired successfully.

The final image builds without errors, the container starts successfully, and the application runs on port 8080.