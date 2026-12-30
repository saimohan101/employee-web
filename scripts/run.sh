set -eu
if docker inspect employee-web >/dev/null 2>&1; then docker rm -f employee-web; fi
docker run -d --name employee-web -p 127.0.0.1:8082:8080 "$1"
for i in {1..45}; do
 if curl -fsS http://127.0.0.1:8082/employee-web/ | grep -F "Employee Web $2"; then exit 0; fi
 sleep 2
done
docker logs employee-web
exit 1
