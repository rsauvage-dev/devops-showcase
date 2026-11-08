package fr.rsauvage.devopsshowcase.app.thing;

import org.springframework.web.servlet.function.ServerRequest;
import org.springframework.web.servlet.function.ServerResponse;

public class ThingHandler {
    private final ThingService thingService;

    public ThingHandler(ThingService thingService) {
        this.thingService = thingService;
    }

    public ServerResponse findAllThings(ServerRequest request) {
        return ServerResponse.ok().body(this.thingService.findAllThings());
    }
}
