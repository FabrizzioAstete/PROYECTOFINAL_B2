// Evidencias de replicación asíncrona MongoDB. Ejecutar en mongo1 (PRIMARIO):  docker exec -it mongo1 mongosh
// Los pasos 2, 5 y 6 se hacen en OTRAS terminales (comentados). Capturar cada salida para el informe.

// 1) Topología y estado de cada miembro (PRIMARY / SECONDARY / SECONDARY oculto retardado)
rs.status().members.map(m => m.name + ' -> ' + m.stateStr);
rs.conf().members.map(m => ({ host:m.host, priority:m.priority, hidden:m.hidden, delay:m.secondaryDelaySecs }));

// 2) Escritura en el PRIMARIO con w:1 (se confirma sin esperar a los secundarios = ASÍNCRONA)
use('mypeinventario');
db.prueba_replica.insertOne({ origen:'mongo1', modo:'w1', ts:new Date() }, { writeConcern:{ w:1 } });
//    Inmediatamente, en otra terminal (secundario normal):
//      docker exec -it mongo2 mongosh --eval "db.getMongo().setReadPref('secondary'); db.getSiblingDB('mypeinventario').prueba_replica.find()"
//    -> aparece casi al instante (retraso de milisegundos).
//    En el secundario RETARDADO (mongo3, visible sólo conectándose directo):
//      docker exec -it mongo3 mongosh --eval "db.getMongo().setReadPref('secondary'); db.getSiblingDB('mypeinventario').prueba_replica.find()"
//    -> NO aparece hasta pasados 10 s: evidencia de que la replicación es asíncrona.

// 3) Retraso de replicación por miembro
rs.printSecondaryReplicationInfo();

// 4) Consistencia configurable: w:1 (asíncrono) vs w:'majority' (espera a la mayoría votante)
db.prueba_replica.insertOne({ modo:'majority', ts:new Date() }, { writeConcern:{ w:'majority', wtimeout:5000 } });

// 5) Tolerancia a fallos (failover): en otra terminal -> docker stop mongo1
//    Luego en mongo2:  rs.status().members.map(m => m.name + ' -> ' + m.stateStr)   (se elige nuevo PRIMARY en ~10 s)
//    Insertar en el nuevo primario y recuperar:  docker start mongo1   (mongo1 vuelve como SECUNDARIO y se pone al día vía oplog)

// 6) Tamaño y ventana del oplog (de dónde leen los secundarios)
rs.printReplicationInfo();
