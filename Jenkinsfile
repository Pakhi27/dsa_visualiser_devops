pipeline {
  agent any

  environment {
    DOCKERHUB_CREDENTIALS = 'dockerhub-creds'         // Jenkins credentials id (username/password or token)
    DOCKER_IMAGE = "YOUR_DOCKERHUB_USER/dsa-visualizer" // replace
    REMOTE_SSH = 'deploy-ssh'                         // Jenkins SSH credentials id
    REMOTE_HOST = 'YOUR_REMOTE_HOST'                  // e.g. 203.0.113.10
    REMOTE_USER = 'ubuntu'                            // SSH user
    REMOTE_DOCKER_COMPOSE_PATH = '/home/ubuntu/deploy'// where to run docker-compose on remote
    IMAGE_TAG = "${env.BUILD_NUMBER}"
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Install & Build') {
      steps {
        sh 'npm ci'
        sh 'npm run build'
      }
    }

    stage('Build Docker Image') {
      steps {
        script {
          sh "docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} ."
          sh "docker tag ${DOCKER_IMAGE}:${IMAGE_TAG} ${DOCKER_IMAGE}:latest"
        }
      }
    }

    stage('Login DockerHub & Push') {
      steps {
        withCredentials([usernamePassword(credentialsId: env.DOCKERHUB_CREDENTIALS, usernameVariable: 'DB_USER', passwordVariable: 'DB_PASS')]) {
          sh "echo $DB_PASS | docker login -u $DB_USER --password-stdin"
          sh "docker push ${DOCKER_IMAGE}:${IMAGE_TAG}"
          sh "docker push ${DOCKER_IMAGE}:latest"
        }
      }
    }

    stage('Deploy to Remote') {
      steps {
        // Using ssh to run remote commands: pull & restart container
        withCredentials([sshUserPrivateKey(credentialsId: env.REMOTE_SSH, keyFileVariable: 'SSH_KEY')]) {
          sh """
            chmod 600 $SSH_KEY
            ssh -o StrictHostKeyChecking=no -i $SSH_KEY ${env.REMOTE_USER}@${env.REMOTE_HOST} '
              set -e
              mkdir -p ${env.REMOTE_DOCKER_COMPOSE_PATH}
              cd ${env.REMOTE_DOCKER_COMPOSE_PATH}
              # create or update docker-compose.yml with the latest image
              cat > docker-compose.yml <<EOF
version: "3.8"
services:
  dsa-visualizer:
    image: ${DOCKER_IMAGE}:${IMAGE_TAG}
    ports:
      - "80:80"
    restart: unless-stopped
EOF
              # pull and restart
              docker-compose pull || true
              docker-compose up -d --force-recreate
              docker image prune -f
            '
          """
        }
      }
    }
  }

  post {
    always {
      cleanWs()
    }
  }
}
