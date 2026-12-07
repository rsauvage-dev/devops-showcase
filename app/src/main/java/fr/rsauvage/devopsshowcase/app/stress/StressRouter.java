package fr.rsauvage.devopsshowcase.app.stress;

import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.RouterFunctions;
import org.springframework.web.servlet.function.ServerResponse;

public class StressRouter {
    public static RouterFunction<ServerResponse> stressRoutes(StressHandler handler) {
        return RouterFunctions.route()
                .GET("/api/stress/basic", handler::basic)
                .GET("/api/stress/sleep", handler::sleep)
                .GET("/api/stress/database-read-write", handler::databaseReadWrite)
                .GET("/api/stress/database-read", handler::databaseRead)
                .build();
    }
}
