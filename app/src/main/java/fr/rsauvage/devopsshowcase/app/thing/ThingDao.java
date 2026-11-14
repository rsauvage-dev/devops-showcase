package fr.rsauvage.devopsshowcase.app.thing;

import org.springframework.jdbc.core.DataClassRowMapper;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;

import java.util.List;

public class ThingDao {
    private final NamedParameterJdbcTemplate jdbcTemplate;

    public ThingDao(NamedParameterJdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public List<Thing> findAllThings() {
        return jdbcTemplate.query("SELECT * FROM thing", new DataClassRowMapper<>(Thing.class));
    }
}
