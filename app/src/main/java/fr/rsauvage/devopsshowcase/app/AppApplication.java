package fr.rsauvage.devopsshowcase.app;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import fr.rsauvage.devopsshowcase.app.health.HealthModule;
import fr.rsauvage.devopsshowcase.app.stress.StressModule;
import fr.rsauvage.devopsshowcase.app.thing.ThingModule;
import org.springframework.beans.factory.BeanRegistrar;
import org.springframework.beans.factory.BeanRegistry;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.EnableAutoConfiguration;
import org.springframework.boot.jdbc.autoconfigure.DataSourceAutoConfiguration;
import org.springframework.context.annotation.Import;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;

@EnableAutoConfiguration(exclude = DataSourceAutoConfiguration.class)
@Import(value = {AppApplication.AppModule.class, HealthModule.class, StressModule.class, ThingModule.class})
public class AppApplication {

    public static void main(String[] args) {
        SpringApplication.run(AppApplication.class, args);
    }

    public static class AppModule implements BeanRegistrar {

        @Override
        public void register(BeanRegistry registry, Environment env) {
            registry.registerBean("dataSource", HikariDataSource.class, spec -> spec.supplier(context -> {
                var config = new HikariConfig();
                config.setJdbcUrl("jdbc:postgresql://%s:5432/%s".formatted(env.getRequiredProperty("DATABASE_HOST"), env.getRequiredProperty("DATABASE_NAME")));
                config.setUsername(env.getRequiredProperty("DATABASE_USER"));
                config.setPassword(env.getRequiredProperty("DATABASE_PASSWORD"));
                config.setMaximumPoolSize(5);
                config.setMinimumIdle(2);
                config.setIdleTimeout(30_000);
                return new HikariDataSource(config);
            }));
            registry.registerBean("jdbcTemplate", NamedParameterJdbcTemplate.class, spec -> spec.supplier(context -> new NamedParameterJdbcTemplate(context.bean("dataSource", HikariDataSource.class))));
            registry.registerBean("roDataSource", HikariDataSource.class, spec -> spec.supplier(context -> {
                var config = new HikariConfig();
                config.setJdbcUrl("jdbc:postgresql://%s:5432/%s".formatted(env.getRequiredProperty("DATABASE_READONLY_HOST"), env.getRequiredProperty("DATABASE_NAME")));
                config.setUsername(env.getRequiredProperty("DATABASE_USER"));
                config.setPassword(env.getRequiredProperty("DATABASE_PASSWORD"));
                config.setMaximumPoolSize(20);
                config.setMinimumIdle(5);
                config.setIdleTimeout(30_000);
                return new HikariDataSource(config);
            }));
            registry.registerBean("roJdbcTemplate", NamedParameterJdbcTemplate.class, spec -> spec.supplier(context -> new NamedParameterJdbcTemplate(context.bean("roDataSource", HikariDataSource.class))));
        }
    }

}
