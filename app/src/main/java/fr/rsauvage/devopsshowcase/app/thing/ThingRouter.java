package fr.rsauvage.devopsshowcase.app.thing;

import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.RouterFunctions;
import org.springframework.web.servlet.function.ServerResponse;

public class ThingRouter {
    public static RouterFunction<ServerResponse> thingRoutes(ThingHandler handler) {
        return RouterFunctions.route()
                .GET("/api/thing", handler::findAllThings)
                .build();
    }
}
