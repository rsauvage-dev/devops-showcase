package fr.rsauvage.devopsshowcase.app.stress;

import fr.rsauvage.devopsshowcase.app.thing.ThingService;
import org.springframework.web.servlet.function.ServerRequest;
import org.springframework.web.servlet.function.ServerResponse;

public class StressHandler {
    private final ThingService thingService;

    public StressHandler(ThingService thingService) {
        this.thingService = thingService;
    }

    public ServerResponse basic(ServerRequest request) {
        return ServerResponse.ok().build();
    }

    public ServerResponse sleep(ServerRequest request) throws InterruptedException {
        Thread.sleep(5000);
        return ServerResponse.ok().build();
    }

    public ServerResponse databaseRead(ServerRequest request) {
        return ServerResponse.ok().body(this.thingService.findAllThingsRo());
    }

    public ServerResponse databaseReadWrite(ServerRequest request) {
        return ServerResponse.ok().body(this.thingService.findAllThings());
    }
}
