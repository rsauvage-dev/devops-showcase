package fr.rsauvage.devopsshowcase.app.health;

import fr.rsauvage.devopsshowcase.app.thing.ThingHandler;
import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.RouterFunctions;
import org.springframework.web.servlet.function.ServerResponse;

public class HealthRouter {
    public static RouterFunction<ServerResponse> healthRoutes(HealthHandler handler) {
        return RouterFunctions.route()
                .GET("/api/health/liveness", handler::isAlive)
                .GET("/api/health/readiness", handler::isReady)
                .build();
    }
}
