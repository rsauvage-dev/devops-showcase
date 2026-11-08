package fr.rsauvage.devopsshowcase.app.thing;

import org.springframework.beans.factory.BeanRegistrar;
import org.springframework.beans.factory.BeanRegistry;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.core.env.Environment;
import org.springframework.web.servlet.function.RouterFunction;

@Configuration
@Import(ThingModule.ThingBeanRegistrar.class)
public class ThingModule {

    public static class ThingBeanRegistrar implements BeanRegistrar {

        @Override
        public void register(BeanRegistry registry, Environment env) {
            registry.registerBean(ThingService.class);
            registry.registerBean(ThingDao.class);
            registry.registerBean(ThingHandler.class);
            registry.registerBean(RouterFunction.class, spec -> spec.supplier(context -> ThingRouter.thingRoutes(context.bean(ThingHandler.class))));
        }
    }
}

