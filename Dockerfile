FROM tomcat:10.1-jdk21-temurin-noble
COPY target/employee-web.war /usr/local/tomcat/webapps/employee-web.war
EXPOSE 8080
