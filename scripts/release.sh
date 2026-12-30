set -euo pipefail
version=$(cat version.txt)
tag="$version-$BUILD_NUMBER-$(date +%s)"
localimage="employee-web:$tag"
docker build -t "$localimage" .
if [[ $DEPLOY_TARGET == tomcat ]]; then
  bash scripts/run.sh "$localimage" "$version"
  exit
fi
account=$(aws sts get-caller-identity --query Account --output text)
registry="$account.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com"
export IMAGE_URI="$registry/$localimage"
export DOCKER_CONFIG=$(mktemp -d)
trap 'rm -rf "$DOCKER_CONFIG"' EXIT
aws ecr get-login-password | docker login --username AWS --password-stdin "$registry"
docker tag "$localimage" "$IMAGE_URI"
docker push "$IMAGE_URI"
echo "$IMAGE_URI" | tee image-uri.txt
case "$DEPLOY_TARGET" in
 ecs) bash scripts/ecs.sh ;;
 kubernetes)
 export KUBECONFIG=/home/builder/training.conf
 k(){ /home/builder/bin/kubectl -n devops-training "$@"; }
 k create secret generic pull-ecr --from-file=.dockerconfigjson="$DOCKER_CONFIG/config.json" --type=kubernetes.io/dockerconfigjson --dry-run=client -o yaml | k apply -f -
 envsubst '${IMAGE_URI}' <k8s/app.yaml | k apply -f -
 k rollout status deployment/employee-web --timeout=300s
 k get deployment,svc
 ;;
 ecr) aws ecr list-images --repository-name employee-web ;;
 *) exit 1 ;;
esac
