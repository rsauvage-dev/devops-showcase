package fr.rsauvage.devopsshowcase.app;

import fr.rsauvage.devopsshowcase.app.thing.ThingModule;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.EnableAutoConfiguration;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.jdbc.autoconfigure.DataSourceAutoConfiguration;
import org.springframework.context.annotation.Import;

@EnableAutoConfiguration(exclude = DataSourceAutoConfiguration.class)
@Import(ThingModule.class)
public class AppApplication {

    public static void main(String[] args) {
        SpringApplication.run(AppApplication.class, args);
    }

}
