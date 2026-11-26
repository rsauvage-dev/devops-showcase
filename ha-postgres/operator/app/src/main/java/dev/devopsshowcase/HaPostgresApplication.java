package dev.devopsshowcase;

import io.javaoperatorsdk.operator.Operator;

public class HaPostgresApplication {
    public static void main(String[] args) {
        Operator operator = new Operator();
        operator.register(new HaPostgresReconcilier());
        operator.start();
    }
}
