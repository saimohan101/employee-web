pipeline {
  agent { label 'docker' }
  options { disableConcurrentBuilds(); skipDefaultCheckout(); timeout(time: 30, unit: 'MINUTES') }
  parameters { choice(name: 'DEPLOY_TARGET', choices: ['ci','tomcat','ecr','ecs','kubernetes'], description: 'Choose one target') }
  environment { AWS_DEFAULT_REGION = 'ap-southeast-2' }
  stages {
    stage('Checkout and package') {
      steps {
        deleteDir()
        checkout scm
        sh '''
          git rev-parse --short=12 HEAD > version.txt
          sed -i "s/VERSION_ID/$(cat version.txt)/" src/main/webapp/index.html
          mvn -B clean verify
          unzip -p target/employee-web.war index.html | grep -F "Employee Web $(cat version.txt)"
        '''
        archiveArtifacts artifacts: 'target/*.war,version.txt', fingerprint: true
      }
    }
    stage('Approval') {
      when { expression { params.DEPLOY_TARGET in ['tomcat','ecs','kubernetes'] } }
      steps { input message: "Deploy to ${params.DEPLOY_TARGET}?" }
    }
    stage('Build and release') {
      when { expression { params.DEPLOY_TARGET != 'ci' } }
      steps { sh 'bash scripts/release.sh' }
      post { always { archiveArtifacts artifacts: 'image-uri.txt,previous-task-definition.txt,new-task.txt', allowEmptyArchive: true } }
    }
  }
}
