package fr.rsauvage.devopsshowcase.app.stress;

import org.springframework.beans.factory.BeanRegistrar;
import org.springframework.beans.factory.BeanRegistry;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.core.env.Environment;
import org.springframework.web.servlet.function.RouterFunction;

@Configuration
@Import(StressModule.StressBeanRegistrar.class)
public class StressModule {

    public static class StressBeanRegistrar implements BeanRegistrar {

        @Override
        public void register(BeanRegistry registry, Environment env) {
            registry.registerBean(StressHandler.class);
            registry.registerBean(RouterFunction.class, spec -> spec.supplier(context -> StressRouter.stressRoutes(context.bean(StressHandler.class))));
        }
    }
}

