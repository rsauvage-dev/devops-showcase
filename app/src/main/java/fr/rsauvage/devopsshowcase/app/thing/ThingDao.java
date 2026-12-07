package fr.rsauvage.devopsshowcase.app.thing;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.DataClassRowMapper;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;

import java.util.List;

public class ThingDao {
    private final NamedParameterJdbcTemplate jdbcTemplate;
    private final NamedParameterJdbcTemplate roJdbcTemplate;

    public ThingDao(@Qualifier("jdbcTemplate") NamedParameterJdbcTemplate jdbcTemplate,
                    @Qualifier("roJdbcTemplate") NamedParameterJdbcTemplate roJdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
        this.roJdbcTemplate = roJdbcTemplate;
    }

    public List<Thing> findAllThings() {
        return jdbcTemplate.query("SELECT * FROM thing", new DataClassRowMapper<>(Thing.class));
    }

    public List<Thing> findAllThingsRo() {
        return roJdbcTemplate.query("SELECT * FROM thing", new DataClassRowMapper<>(Thing.class));
    }
}
