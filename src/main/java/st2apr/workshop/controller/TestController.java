package st2apr.workshop.controller;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import java.util.Random;

@RestController
public class TestController {
    private static final Logger log = LoggerFactory.getLogger(TestController.class);
    private final Random random = new Random();

    @GetMapping("/slow")
    public ResponseEntity<String> slow() throws InterruptedException {
        Thread.sleep(random.nextInt(2000));
        return ResponseEntity.ok("slow response");
    }

    @GetMapping("/boom")
    public ResponseEntity<String> boom() {
        if (random.nextDouble() < 0.3) {
            log.error("Simulated error on /boom");
            return ResponseEntity.internalServerError().body("simulated error");
        }
        return ResponseEntity.ok("ok");
    }
}
