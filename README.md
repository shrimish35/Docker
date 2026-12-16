# Docker Hands-On Examples

Ten small projects covering Dockerfiles, FastAPI, Docker Compose, and Kubernetes. Each project is independent; run commands from its directory.

## Prerequisites

Install and start Docker Engine or Docker Desktop with the Compose plugin. Check both tools:

```sh
docker --version
docker compose version
```

Clone this repository and enter the examples directory:

```sh
git clone https://github.com/shrimish35/Docker.git
cd Docker/docker-hands-on
```

The MySQL usernames and passwords in these examples are public, training-only values. Do not use them in production or expose these services to untrusted networks. Ports published without a host address can be accessible from outside the machine. Change them to `127.0.0.1:HOST_PORT:CONTAINER_PORT` to restrict access to the host.

| Directory | Exercise |
| --- | --- |
| `python-docker-demo` | Basic Python Dockerfile |
| `fastapi-docker` | FastAPI image and container |
| `docker-compose-demo` | One Nginx service |
| `compose-multiple` | Two Nginx services |
| `compose-mysql` | MySQL environment variables |
| `compose-volume-demo` | Persistent MySQL volume |
| `compose-network-demo` | Service discovery and custom network |
| `mysql-phpmyadmin` | MySQL and phpMyAdmin |
| `fastapi-compose` | Build and run FastAPI with Compose |
| `mysql-kubernetes` | MySQL on Kubernetes with persistent storage |

## 1. Basic Python Application

```sh
cd python-docker-demo
docker build -t python-demo:1.0 .
docker images
docker run --name python-container python-demo:1.0
```

Expected output:

```text
Welcome to Docker
Addition: 300
```

Remove the stopped container before reusing its name: `docker rm python-container`.

`docker build` builds an image; `-t python-demo:1.0` sets its name and tag, and `.` supplies the current directory as the build context.

### How the Dockerfile executes

1. `FROM python:3.12-slim` selects the official lightweight Debian-based Python image, pulling it if necessary.
2. `WORKDIR /app` creates and selects `/app` inside the image. Subsequent relative paths and commands use this directory.
3. `COPY app.py .` copies `app.py` from the build context to `/app/app.py` in the image.
4. `CMD ["python", "app.py"]` sets the default command. It does not execute during the build; Docker runs it when a container starts. A command supplied to `docker run` can override it.

## 2. FastAPI Application

```sh
cd fastapi-docker
docker build -t fastapi-employee:1.0 .
docker run -d --name fastapi-app -p 8000:8000 fastapi-employee:1.0
```

| URL | Result |
| --- | --- |
| http://localhost:8000/ | Home message |
| http://localhost:8000/employees | All employees |
| http://localhost:8000/employees/101 | Employee 101; missing IDs return 404 |
| http://localhost:8000/health | Health status |
| http://localhost:8000/docs | Interactive API documentation |

```sh
docker logs fastapi-app
docker logs -f fastapi-app
```

Press Ctrl+C to stop following logs. To inspect the running container:

```sh
docker exec -it fastapi-app bash
pwd
ls
python --version
pip list
exit
```

Exiting this shell does not stop the application. Clean up with `docker stop fastapi-app` followed by `docker rm fastapi-app`.

### FastAPI Dockerfile details

`COPY requirements.txt .` copies dependencies into `/app`. `RUN pip install --no-cache-dir -r requirements.txt` installs them during the image build; `--no-cache-dir` avoids storing pip's download cache, not Docker's build cache. `COPY . .` then copies the application from the build context, excluding files listed in `.dockerignore`. Copying dependencies first lets Docker reuse the install layer when only application code changes.

`EXPOSE 8000` documents the container port; it does not publish it. `-p 8000:8000` maps host port 8000 to container port 8000. For a different host port, use `-p 9090:8000` and visit http://localhost:9090/docs.

`CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]` starts Uvicorn when the container starts. `main:app` refers to the `app` object in `main.py`. Binding `0.0.0.0` lets the server accept connections through the container network; binding only `127.0.0.1` generally prevents access through a published port.

`RUN` executes at build time and creates an image layer. `CMD` sets the default startup command; only the last `CMD` is effective. `docker run` creates and starts a new container, while `docker exec` starts an additional process in an existing running container. Container names and IDs can both be used with commands such as `docker stop`, `start`, `restart`, `logs`, `inspect`, and `rm`.

## Docker Compose

Compose defines services, networks, volumes, environment variables, port mappings, and dependencies in YAML. YAML uses spaces for indentation, colons for key-value pairs, and hyphens for list items. Use `docker compose`, the modern plugin syntax; `docker-compose` is the older standalone command.

When `docker compose up -d` runs, Compose reads the configuration, pulls or builds images as needed, creates the network and containers, and starts the services in the background. Service names provide DNS names on shared Compose networks. `depends_on` establishes startup order but does not by itself guarantee readiness.

### 3. One Nginx Service

```sh
cd docker-compose-demo
docker compose up -d
docker compose ps
```

Visit http://localhost:8080/ for the Nginx welcome page. `web` is the service name; `nginx-demo` is the container name. `8080:80` maps the host port to the container port. Stop and remove the container and default network with `docker compose down`.

The equivalent standalone command is `docker run -d --name nginx-demo -p 8080:80 nginx:alpine`.

### 4. Two Nginx Services

```sh
cd compose-multiple
docker compose up -d
docker compose ps
docker compose stop web1
docker compose start web1
docker compose restart web2
docker compose down
```

While running, open http://localhost:8081/ and http://localhost:8082/. Both services listen on port 80 inside separate containers, but publish different host ports.

### 5. MySQL Environment Variables

```sh
cd compose-mysql
docker compose up -d
docker compose logs -f mysql
```

Wait for MySQL to report it is ready, then press Ctrl+C. `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`, `MYSQL_USER`, and `MYSQL_PASSWORD` initialize the root password, database, and application user when the data directory is empty. The host mapping binds MySQL to `127.0.0.1:3307`.

Connect interactively using `docker compose exec mysql mysql -u root -p` and enter `Root123`. Execute the statements in `employees.sql`, or exit the client and run:

```sh
docker compose exec -T mysql sh -c 'exec mysql -u root -p"$MYSQL_ROOT_PASSWORD" companydb' < employees.sql
```

The import uses the training password already set inside the container. Run the SQL only once per initialized database, because it creates a table. Use `docker compose down` to remove the container. This example does not declare a named volume.

### 6. Persistent MySQL Volume

```sh
cd compose-volume-demo
docker compose up -d
docker compose logs -f db
```

Wait until MySQL is ready and press Ctrl+C. Connect using `docker compose exec db mysql -u root -p` with password `Root123` and execute `students.sql`, or run:

```sh
docker compose exec -T db sh -c 'exec mysql -u root -p"$MYSQL_ROOT_PASSWORD" companydb' < students.sql
docker volume ls
docker compose down
docker compose up -d
```

After MySQL is ready again, connect and run `USE companydb; SELECT * FROM students;`. The `mysql_data` named volume persists independently of the container and is normally prefixed with the Compose project name. `docker compose down` preserves the volume. **`docker compose down -v` deletes the named volume and its database data.** MySQL initialization variables do not update an already initialized volume.

### 7. Networking

```sh
cd compose-network-demo
docker compose up -d
docker network ls
docker compose exec container1 ping -c 4 container2
docker compose down
```

Compose's default network resolves the service name `container2` to its container address. To try the separately defined bridge network:

```sh
docker compose -f compose.custom.yaml up -d
docker compose -f compose.custom.yaml exec container1 ping -c 4 container2
docker compose -f compose.custom.yaml down
```

### 8. MySQL and phpMyAdmin

```sh
cd mysql-phpmyadmin
docker compose up -d
docker compose logs -f db
```

When MySQL is ready, visit http://localhost:8085/ and log in with `appuser` / `App123`. `PMA_HOST: db` identifies the database by its service name; `localhost` inside phpMyAdmin would refer to the phpMyAdmin container itself. `depends_on` starts the database container first but does not wait for MySQL to become ready. Use `docker compose down` to stop the services and preserve the database volume.

### 9. FastAPI with Compose

```sh
cd fastapi-compose
docker compose up -d --build
docker compose ps
```

Visit http://localhost:8000/docs and try `/` and `/employees`. Change the home message in `main.py`, then run `docker compose up -d --build` again to rebuild and recreate the service. Stop it with `docker compose down`. Stop the standalone FastAPI container first if it already occupies port 8000.

`build: .` builds from the local Dockerfile, while `image: fastapi-demo:1.0` names the resulting image. `image` alone can select an existing or pulled image; `build` creates one from build instructions.

## 10. MySQL on Kubernetes

This exercise also requires `kubectl`, a running Kubernetes cluster, and a default StorageClass capable of provisioning a 1 GiB ReadWriteOnce volume. From `docker-hands-on`, run:

```sh
cd mysql-kubernetes
kubectl apply -f secret.yaml -f pvc.yaml
kubectl apply -f mysql.yaml
kubectl get pods
kubectl get svc
kubectl get pvc
kubectl logs deployment/mysql-deployment
```

Wait for the claim to be bound and the MySQL logs to report that the server is ready for connections. Then connect and enter the demo password `demo-password`:

```sh
kubectl exec -it deployment/mysql-deployment -- mysql -u employee_user -p
```

Run the following SQL in the MySQL client:

```sql
SHOW DATABASES;
USE employee_db;
CREATE TABLE employees (
	id INT PRIMARY KEY,
	name VARCHAR(100),
	salary DECIMAL(10,2)
);
INSERT INTO employees VALUES (101, 'Rahul', 75000);
SELECT * FROM employees;
```

Exit MySQL, find the actual Pod name, and delete that Pod:

```sh
kubectl get pods -l app=mysql
kubectl delete pod YOUR_MYSQL_POD_NAME
kubectl get pods -l app=mysql
kubectl logs deployment/mysql-deployment
```

Once the replacement Pod is running and MySQL reports it is ready, reconnect with the same command and password. Run `USE employee_db; SELECT * FROM employees;` to verify that the row remains on the persistent volume. Run the `CREATE TABLE` and `INSERT` statements only once per initialized database.

The Secret contains public, plaintext training credentials and uses the same password for root and the application user. Never use these credentials in production. MySQL's initialization environment variables apply only to an empty data directory; changing the Secret does not change existing database passwords. The ClusterIP service is accessible within the cluster.

To remove the Deployment, Service, and Secret while keeping the data, run `kubectl delete -f mysql.yaml -f secret.yaml`. To remove the claim as well, run `kubectl delete -f pvc.yaml`; depending on the storage reclaim policy, this can permanently delete the database data. This is a simplified single-instance lab. Production deployments typically use a StatefulSet, a database operator, or a managed database such as AWS RDS.