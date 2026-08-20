\# Dockerfile Repair Lab - Debugging Notes



\## 1. Original Build Failure



The initial build was reproduced using:



```bash

docker build -t app:broken .

```



The first failure occurred at Dockerfile line 1:



```text

FROM node:notfound

```



Docker reported that `node:notfound` could not be resolved because the image tag does not exist.



\## 2. Failures Identified



| Break Family    | Problem                                | Cause                                              | Repair                             |

| --------------- | -------------------------------------- | -------------------------------------------------- | ---------------------------------- |

| Base image      | `node:notfound`                        | Invalid Node.js image tag                          | Changed to `node:20-alpine`        |

| WORKDIR / paths | `WORKDIR /wrong`                       | Incorrect application directory                    | Set `WORKDIR /app`                 |

| Dependencies    | `npm install package-lock.json`        | Incorrect dependency installation                  | Changed to `npm ci`                |

| Build context   | `COPY missing-folder ./missing-folder` | Folder does not exist                              | Removed invalid COPY instruction   |

| Build context   | `src` excluded by `.dockerignore`      | Application source was excluded from build context | Removed `src` from `.dockerignore` |

| Startup command | `npm run production`                   | No `production` script exists                      | Changed to `npm start`             |



\## 3. Layer Optimization



The original Dockerfile copied the entire project before installing dependencies.



The repaired Dockerfile copies dependency manifests first:



```dockerfile

COPY package\*.json ./

RUN npm ci

COPY . .

```



This improves Docker layer caching because the dependency layer can be reused when application source files change.



The lightweight `node:20-alpine` image was also selected to reduce the base image footprint.



\## 4. Final Dockerfile



```dockerfile

FROM node:20-alpine



WORKDIR /app



COPY package\*.json ./



RUN npm ci



COPY . .



EXPOSE 8080



CMD \["npm", "start"]

```



\## 5. Final .dockerignore



```text

node\_modules

.env

```



The `src` directory was removed from `.dockerignore` because `app.js` requires `./src/routes`.



\## 6. Build Validation



The repaired image was successfully built with:



```bash

docker build -t app:fixed .

```



The build completed all stages successfully:



```text

\[1/5] FROM node:20-alpine

\[2/5] WORKDIR /app

\[3/5] COPY package\*.json ./

\[4/5] RUN npm ci

\[5/5] COPY . .

```



The image was successfully tagged as:



```text

app:fixed

```



\## 7. Runtime Validation



The container was started with:



```bash

docker run --name docker-lab -p 8080:8080 app:fixed

```



The application was successfully accessible at:



```text

http://localhost:8080

```



The browser displayed:



\*\*Docker Repair Lab Running Successfully\*\*



This confirms that the repaired image builds successfully and the application starts correctly inside the container.



