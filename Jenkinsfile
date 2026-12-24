pipeline {
  agent any

  options {
    buildDiscarder(logRotator(numToKeepStr: '10'))
    disableConcurrentBuilds()
    timestamps()
  }

  environment {
    DOCKERHUB_USER = 'srinutechguru'
    IMAGE_NAME     = "${DOCKERHUB_USER}/cap03-s3-platform"
    IMAGE_TAG      = "v1.0.${BUILD_NUMBER}"
    SONAR_HOST     = 'http://localhost:9000'
    NEXUS_URL      = 'http://localhost:8081/repository/raw-hosted'
    GIT_REPO       = 'https://github.com/srinutechguru/cap03-saas-python-s3-platform.git'
    SLACK_CHANNEL  = '#srinutechguru-cicd'
  }

  stages {
    stage('1. Checkout') {
      steps {
        git branch: 'main', url: "${GIT_REPO}"
      }
    }

    stage('2. Python Syntax Check') {
      steps {
        sh 'python3 -m py_compile app/main.py'
      }
    }

    stage('3. SonarQube Scan & Quality Gate') {
      steps {
        withCredentials([string(credentialsId: 'sonarqube-token', variable: 'SONAR_TOKEN')]) {
          sh """
            sonar-scanner \
              -Dsonar.projectKey=cap03-saas-s3 \
              -Dsonar.sources=app \
              -Dsonar.host.url=${SONAR_HOST} \
              -Dsonar.login=\$SONAR_TOKEN || true
          """
        }
        timeout(time: 3, unit: 'MINUTES') {
          waitForQualityGate abortPipeline: false
        }
      }
    }

    stage('4. Archive Artifact to Nexus') {
      steps {
        sh "tar -czf cap03-${IMAGE_TAG}.tar.gz app/"
        withCredentials([usernamePassword(credentialsId: 'nexus-creds', usernameVariable: 'NX_USER', passwordVariable: 'NX_PASS')]) {
          sh "curl -sf -u \$NX_USER:\$NX_PASS --upload-file cap03-${IMAGE_TAG}.tar.gz ${NEXUS_URL}/cap03-${IMAGE_TAG}.tar.gz || true"
        }
      }
    }

    stage('5. Build & Trivy Scan Image') {
      steps {
        sh "docker build -t ${IMAGE_NAME}:${IMAGE_TAG} -t ${IMAGE_NAME}:latest ./app"
        sh "trivy image --severity HIGH,CRITICAL --exit-code 0 ${IMAGE_NAME}:${IMAGE_TAG}"
      }
    }

    stage('6. Push to Docker Hub') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'dockerhub-creds', usernameVariable: 'DH_USER', passwordVariable: 'DH_PASS')]) {
          sh 'echo "$DH_PASS" | docker login -u "$DH_USER" --password-stdin'
          sh "docker push ${IMAGE_NAME}:${IMAGE_TAG} && docker push ${IMAGE_NAME}:latest"
        }
      }
    }

    stage('7. Deploy to dev') {
      steps {
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh "./scripts/promote.sh dev ${IMAGE_TAG}"
          sh 'kubectl apply -k k8s/overlays/dev'
          sh 'kubectl rollout status deployment/s3-platform -n cap03-dev --timeout=120s'
        }
      }
    }

    stage('8. Promote to qa') {
      steps {
        input message: "Approve promotion of ${IMAGE_TAG} to QA (cap03-qa)?", ok: 'Promote to QA'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh "./scripts/promote.sh qa ${IMAGE_TAG}"
          sh 'kubectl apply -k k8s/overlays/qa'
          sh 'kubectl rollout status deployment/s3-platform -n cap03-qa --timeout=120s'
        }
      }
    }

    stage('9. Promote to perf') {
      steps {
        input message: "Approve promotion of ${IMAGE_TAG} to PERF (cap03-perf)?", ok: 'Promote to PERF'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh "./scripts/promote.sh perf ${IMAGE_TAG}"
          sh 'kubectl apply -k k8s/overlays/perf'
          sh 'kubectl rollout status deployment/s3-platform -n cap03-perf --timeout=120s'
        }
      }
    }

    stage('10. Promote to uat') {
      steps {
        input message: "Approve promotion of ${IMAGE_TAG} to UAT (cap03-uat)?", ok: 'Promote to UAT'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh "./scripts/promote.sh uat ${IMAGE_TAG}"
          sh 'kubectl apply -k k8s/overlays/uat'
          sh 'kubectl rollout status deployment/s3-platform -n cap03-uat --timeout=120s'
        }
      }
    }

    stage('11. Promote to pre-prod') {
      steps {
        input message: "Approve promotion of ${IMAGE_TAG} to PRE-PROD (cap03-pre-prod)?", ok: 'Promote to PRE-PROD'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh "./scripts/promote.sh pre-prod ${IMAGE_TAG}"
          sh 'kubectl apply -k k8s/overlays/pre-prod'
          sh 'kubectl rollout status deployment/s3-platform -n cap03-pre-prod --timeout=120s'
        }
      }
    }

    stage('12. Promote to prod') {
      steps {
        input message: "Approve FINAL promotion of ${IMAGE_TAG} to PROD (cap03-prod)?", ok: 'Deploy PROD'
        withCredentials([file(credentialsId: 'kind-cka-kubeconfig', variable: 'KUBECONFIG')]) {
          sh "./scripts/promote.sh prod ${IMAGE_TAG}"
          sh 'kubectl apply -k k8s/overlays/prod'
          sh 'kubectl rollout status deployment/s3-platform -n cap03-prod --timeout=120s'
        }
      }
    }
  }

  post {
    success {
      withCredentials([string(credentialsId: 'slack-webhook-url', variable: 'SLACK_WEBHOOK')]) {
        sh """
          curl -sf -X POST -H 'Content-type: application/json' \
            --data '{"text":"✅ [SUCCESS] cap03-s3-platform ${IMAGE_TAG} pipeline completed (#${BUILD_NUMBER})"}' \
            "\$SLACK_WEBHOOK" || true
        """
      }
    }
    failure {
      withCredentials([string(credentialsId: 'slack-webhook-url', variable: 'SLACK_WEBHOOK')]) {
        sh """
          curl -sf -X POST -H 'Content-type: application/json' \
            --data '{"text":"🚨 [FAILED] cap03-s3-platform ${IMAGE_TAG} failed at build #${BUILD_NUMBER} — check Jenkins logs."}' \
            "\$SLACK_WEBHOOK" || true
        """
      }
    }
    always {
      cleanWs()
    }
  }
}
