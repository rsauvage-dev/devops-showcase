package fr.rsauvage.devopsshowcase.app.thing;

import java.util.List;

public class ThingDao {
    public List<Thing> findAllThings() {
        return List.of(
                new Thing("1", "Thing 1"),
                new Thing("2", "Thing 2"),
                new Thing("3", "Thing 3")
        );
    }
}
