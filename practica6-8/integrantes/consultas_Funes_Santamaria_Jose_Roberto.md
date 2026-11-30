* **Consulta 1:** Reunión externa izquierda



Pregunta: ¿Qué cuentas bancarias y saldos tiene cada persona física de la muestra, conservando incluso a quienes no tienen incluso una cuenta vinculada a una transacción?



Escritura en álgebra relacional: 

PF\_Cuentas = persona\_fisica ⟕ cuenta\_bancaria

π rfc, nombre, numero\_cuenta, saldo (PF\_Cuentas)



Consulta en Relax:



!\[Primerconsulta](/evidencias/Consulta1\_Funes.png)



Consulta en pgAdmin:



!\[Primerconsulta](/evidencias/consulta1\_sql\_Funes.png)



* **Consulta 2:** Reunión múltiple + selección comparativa + proyección



Pregunta: ¿Qué operaciones vulnerables se pactaron por encima del valor comercial del bien involucrado (posible señal de sobrevaluación), y qué institución notarial las registró?



Escritura en álgebra relacional:



Ops\_Bien = operacion\_vulnerable ⋈ bien

Ops\_Sobrevaloradas = σ valor\_pactado > valor\_comercial (Ops\_Bien)

Ops\_Notaria = Ops\_Sobrevaloradas ⋈ entidad\_reportante

π id\_operacion, rfc, tipo\_bien, valor\_comercial, valor\_pactado, nombre\_institucion (Ops\_Notaria)



Consulta en Relax:



!\[Consulta2](/evidencias/consulta2\_RelaX\_Funes.png)



Consulta en pgAdmin:



!\[Consulta en sql](/evidencias/consulta2\_sql\_Funes.png)



* **Consulta 3:** Agrupación y agregación sobre reunión (γ + ⋈)



Pregunta: ¿Cuántas alertas se detonaron y cuál es el monto total y el monto máximo de las transacciones sospechosas agrupado por nivel de riesgo?



Escritura en álgebra relacional:



Alertas\_Tx = alerta ⋈ transaccion

γ nivel\_riesgo; count(id\_alerta)->total\_alertas, sum(monto)->monto\_total, max(monto)->monto\_maximo (Alertas\_Tx)



Consulta en Relax:



!\[Consulta en RelaX](/evidencias/consulta3\_RelaX\_Funes.png)



Consulta en pgAdmin:



!\[Consulta en sql](/evidencias/consulta3\_sql\_Funes.png)



