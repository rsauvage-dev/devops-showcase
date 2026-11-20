package dev.devopsshowcase;

import io.javaoperatorsdk.operator.Operator;

public class HaPostgresApplication {
    public static void main(String[] args) {
        Operator operator = new Operator();
        operator.register(new HaPostgresReconcilier());
        operator.start();
    }
}


/*
    TODO
    Se renseigner sur la relation primary / standby postgres
     
    1) Créer statefulset


    2) Mettre le 0 en primary


 */