package fr.rsauvage.devopsshowcase.app.health;

import org.springframework.beans.factory.BeanRegistrar;
import org.springframework.beans.factory.BeanRegistry;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.core.env.Environment;
import org.springframework.web.servlet.function.RouterFunction;

@Configuration
@Import(HealthModule.HealthBeanRegistrar.class)
public class HealthModule {

    public static class HealthBeanRegistrar implements BeanRegistrar {

        @Override
        public void register(BeanRegistry registry, Environment env) {
            registry.registerBean(HealthHandler.class);
            registry.registerBean(RouterFunction.class, spec -> spec.supplier(context -> HealthRouter.healthRoutes(context.bean(HealthHandler.class))));
        }
    }
}

