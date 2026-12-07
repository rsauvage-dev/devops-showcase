package fr.rsauvage.devopsshowcase.app.thing;

import java.util.List;

public class ThingService {
    private final ThingDao thingDao;

    public ThingService(ThingDao thingDao) {
        this.thingDao = thingDao;
    }

    public List<Thing> findAllThings() {
        return this.thingDao.findAllThings();
    }

    public List<Thing> findAllThingsRo() {
        return this.thingDao.findAllThingsRo();
    }
}
