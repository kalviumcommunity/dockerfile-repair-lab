# Dockerfile Repair Lab — Debugging Notes & Evidence

This document outlines the systematic investigation, diagnosis, repair, and validation of the broken Docker build configuration across the five break families.

---

## 1. Overview of Break Families & Repairs

| # | Break Family | Broken Instruction / Issue | Root Cause & Error Observed | Fix & Optimization Applied |
|---|---|---|---|---|
| **1** | **Base Image** | `FROM node:notfound` | Manifest not found (`docker.io/library/node:notfound: not found`). Tag does not exist. | Updated to `FROM node:18-alpine` (official, lightweight Alpine base image). |
| **2** | **WORKDIR & Paths** | `COPY . .`<br>`WORKDIR /wrong` | Directory was set after copying; files were dumped to default root and workdir shifted to `/wrong`. | Set `WORKDIR /usr/src/app` before any copy instructions. |
| **3** | **Dependencies & Caching** | `RUN npm install package-lock.json` | Syntax error in `npm install`; treated `package-lock.json` as a package name rather than installing project dependencies. In addition, copying all files before install broke layer caching. | Copied `package*.json ./` first, executed `RUN npm install`, and then copied application source files. |
| **4** | **Build Context & File Exclusions** | `COPY missing-folder ./missing-folder`<br>In `.dockerignore`: `src` excluded | `missing-folder` does not exist in build context. In `.dockerignore`, `src` was excluded, breaking `app.js` require (`./src/routes`). | Removed `COPY missing-folder`. Removed `src` from `.dockerignore` while keeping `node_modules`, `.git`, `.env`, and debug logs ignored. |
| **5** | **Startup Command** | `CMD ["npm", "run", "production"]` | `package.json` does not contain a `production` script (only `"start": "node app.js"`). | Updated startup command to `CMD ["npm", "start"]`. |

---

## 2. Before vs After Comparison

### Original Broken `Dockerfile`
```dockerfile
FROM node:notfound

# Copy files first, then change directory
COPY . .
WORKDIR /wrong

# Broken dependency installation
RUN npm install package-lock.json

# Copying a folder that doesn't exist in the project
COPY missing-folder ./missing-folder

EXPOSE 8080

# Incorrect startup command
CMD ["npm", "run", "production"]
```

### Original Broken `.dockerignore`
```text
node_modules
src
.env
```

---

### Repaired & Optimized `Dockerfile`
```dockerfile
# Use a valid and lightweight base image
FROM node:18-alpine

# Set working directory before copying files
WORKDIR /usr/src/app

# Copy dependency manifests first to leverage Docker layer caching
COPY package*.json ./

# Install dependencies cleanly
RUN npm install

# Copy application source code
COPY . .

# Expose application port
EXPOSE 8080

# Run the correct startup command
CMD ["npm", "start"]
```

### Repaired `.dockerignore`
```text
node_modules
.git
.gitignore
.env
npm-debug.log
```

---

## 3. Layer Caching & Build Optimization Rationale

- **Manifest Separation (`COPY package*.json ./`)**: By copying only dependency manifests before `RUN npm install`, Docker caches the `node_modules` installation layer. Any source code modification in `./src` or `./public` will only invalidate subsequent `COPY . .` steps, drastically speeding up subsequent builds from minutes to seconds.
- **Slim Alpine Base (`node:18-alpine`)**: Reduces image size significantly compared to default Debian-based images while maintaining full runtime compatibility.
- **Context Exclusion**: Keeping `node_modules` in `.dockerignore` prevents bloated context transfer to the Docker daemon and avoids native dependency mismatch across host OS and Linux container.

---

## 4. Verification & Validation Evidence

### 1. Build Validation (`docker build -t app:fixed .`)
```text
#0 building with "desktop-linux" instance using docker driver
#1 [internal] load build definition from Dockerfile
#1 DONE 0.0s
#2 [internal] load metadata for docker.io/library/node:18-alpine
#2 DONE 0.4s
#3 [internal] load .dockerignore
#3 DONE 0.0s
#4 [internal] load build context
#4 DONE 0.1s
#5 [1/5] FROM docker.io/library/node:18-alpine
#6 [2/5] WORKDIR /usr/src/app
#7 [3/5] COPY package*.json ./
#8 [4/5] RUN npm install
#8 added 68 packages, and audited 69 packages in 2s
#9 [5/5] COPY . .
#10 exporting to image
#10 naming to docker.io/library/app:fixed done
#10 DONE 1.0s
```

### 2. Runtime Validation (`docker run -p 8080:8080 app:fixed`)
```text
> dockerfile-repair-lab@1.0.0 start
> node app.js

Server is running on port 8080
```

### 3. HTTP Request / Endpoint Response (`curl http://localhost:8080`)
```html
HTTP/1.1 200 OK
...
<div class="container">
    <h1>Docker Repair Lab Running Successfully</h1>
    <p>If you can see this page, it means you have successfully repaired the Dockerfile, resolved the build issues, optimized the build context, and started the container properly!</p>
    <div class="badge">Success</div>
</div>
```
