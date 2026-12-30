set -euo pipefail
service(){ aws ecs describe-services --cluster employee-cluster --services employee-service --query 'services[0]' --output json; }
old=$(service | jq -er .taskDefinition)
task=$(aws ecs describe-task-definition --task-definition "$old" --query taskDefinition --output json)
if [[ $(jq -r '.containerDefinitions[0].image' <<<"$task") != *:placeholder ]]; then
 echo "$old" > previous-task-definition.txt
fi
jq --arg image "$IMAGE_URI" '
 {family,executionRoleArn,networkMode,containerDefinitions,requiresCompatibilities,cpu,memory}
 | .containerDefinitions[0].image=$image' <<<"$task" > task.json
new=$(aws ecs register-task-definition --cli-input-json file://task.json --query taskDefinition.taskDefinitionArn --output text)
echo "$new" | tee new-task.txt
aws ecs update-service --cluster employee-cluster --service employee-service --desired-count 1 --task-definition "$new" --query service.taskDefinition
aws ecs wait services-stable --cluster employee-cluster --services employee-service
service | jq -e --arg n "$new" '.taskDefinition==$n and .runningCount==1'
