package fr.rsauvage.devopsshowcase.app.health;

import org.springframework.http.HttpStatus;
import org.springframework.web.servlet.function.ServerRequest;
import org.springframework.web.servlet.function.ServerResponse;

import javax.sql.DataSource;
import java.sql.Connection;

public class HealthHandler {
    private final DataSource dataSource;


    public HealthHandler(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    public ServerResponse isAlive(ServerRequest request) {
        return ServerResponse.ok().build();
    }

    public ServerResponse isReady(ServerRequest request) {
        try (Connection connection = this.dataSource.getConnection()) {
            if (connection.isValid(2)) return ServerResponse.ok().build();
            return ServerResponse.status(HttpStatus.SERVICE_UNAVAILABLE).build();
        } catch (Exception e) {
            return ServerResponse.status(HttpStatus.SERVICE_UNAVAILABLE).build();
        }
    }
}
