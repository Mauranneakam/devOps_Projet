Q1.7: When I click the green Run button, 
the IDE compiles the code, 
loads the dependencies, 
starts the JVM, 
and launches the Spring Boot application.

Q1.8: "Tomcat started on port 8080 (http) with context path '/'" means that the Tomcat web server is running on port 8080 and the application is available at http://localhost:8080/. 
Tomcat was installed automatically by Spring Boot through the spring-boot-starter-web dependency.

Q1.10: @SpringBootApplication configures and enables a Spring Boot application. It combines three annotations: @Configuration, @EnableAutoConfiguration, and @ComponentScan. 
SpringApplication.run(...) starts the Spring application, creates the Spring context, and launches the embedded Tomcat server.

Q1.11: After a code change, you must restart the application because the running application uses the compiled code loaded in memory. 
The changes are not applied until the application is recompiled and restarted.

Part 2

Q2.3: The class needs the @RestController annotation and the method needs the @GetMapping annotation. Under the hood, Spring detects these annotations, creates a controller bean, maps the URL to the method, and calls the method when an HTTP request is received.

Q2.4: Putting this code in the main method is a bad idea because the main method should only start the application. Mixing business logic with the entry point makes the code harder to maintain, test, and reuse. It also makes the application less organized and more difficult to scale.

Q2.5: The conversion was done automatically by Spring Boot using Jackson (the JSON library). When the controller method returned a Java object, Spring converted it into JSON before sending the HTTP response to the browser.

Part 3

1: Spring Boot was trying to automatically configure a database and JPA, but it could not because the database configuration was missing. This shows that a starter not only provides dependencies but also activates auto-configuration for the related features.

Q3.2: The package jakarta.persistence.* comes from the Jakarta Persistence API (JPA). It was added to the project by the spring-boot-starter-data-jpa dependency. New versions of Spring Boot use jakarta instead of javax because Java EE was moved to the Jakarta EE project and the package names were changed from javax.* to jakarta.*.

Q3.3: The first Programmer was a simple POJO (Plain Old Java Object) used only in the application memory. This new Programmer is a JPA entity that can be stored in a database using Hibernate.

4: The methods come from the JpaRepository interface. Spring Data JPA automatically generates the implementation at runtime and creates a repository bean, so no implementation class is needed.

5: Constructor injection is preferred because it makes dependencies explicit, improves testability, and ensures that required dependencies are provided when the object is created. It is also safer and easier to maintain than field injection with @Autowired.

Part 4

1 : PUT replaces the entire resource, while PATCH updates only the specified fields. PATCH fits this operation better because only part of the resource is modified.

2: @Transactional should be used on methods that create, update, or delete data. Spring starts a transaction before the method and commits it when the method succeeds. If an error occurs, it rolls back the changes. It is most important for update operations because it prevents partial updates and keeps the database consistent.

