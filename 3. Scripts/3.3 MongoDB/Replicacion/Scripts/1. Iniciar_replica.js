// Configura el réplica set (ejecutado por iniciar_replica.cmd/.sh dentro de mongo1). Idempotente: si ya existe, solo muestra el estado.
try { rs.status(); print('Réplica set ya iniciado'); } catch (e) {
  rs.initiate({ _id:'rsMype', members:[
    { _id:0, host:'mongo1:27017', priority:2 },                                                // PRIMARIO preferido
    { _id:1, host:'mongo2:27017', priority:1 },                                                // secundario normal
    { _id:2, host:'mongo3:27017', priority:0, hidden:true, secondaryDelaySecs:10, votes:1 }    // secundario retardado 10 s (demostración de asincronía)
  ] });
}
sleep(8000);
rs.status().members.forEach(m => print(m.name + ' -> ' + m.stateStr));
printjson(rs.conf().members.map(m => ({ host:m.host, priority:m.priority, hidden:m.hidden, delaySecs:m.secondaryDelaySecs })));
