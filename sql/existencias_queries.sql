select ano, mes, cuenta, descripcion, cod_art, stock_a_la_fecha, costo_unit_sol, costo_unit_dol
     , to_char(ultima_fecha_compra, 'DD/MM/YYYY') as ultima_fecha_compra, dias_0_60, dias_61_120
     , dias_121_180, dias_181_240, dias_241_360, ano_1, ano_2, ano_3, ano_4, ano_5_mas
  from view_existencias
 where ano = :p_ano
   and mes = :p_mes
   and (
   (:p_antiguedad = 1 and (ano_1 > 0 or ano_2 > 0 or ano_3 > 0 or ano_4 > 0 or ano_5_mas > 0)) or
   (:p_antiguedad = 2 and (ano_2 > 0 or ano_3 > 0 or ano_4 > 0 or ano_5_mas > 0)) or
   (:p_antiguedad = 3 and (ano_3 > 0 or ano_4 > 0 or ano_5_mas > 0)) or
   (:p_antiguedad = 4 and (ano_4 > 0 or ano_5_mas > 0)) or
   (:p_antiguedad = 5 and ano_5_mas > 0) or
   (:p_antiguedad = 0)
   )
--AND    cod_art = 'ALT-3051'
 order by cuenta, descripcion, cod_art;

select * from tmp_mastart_dos;

  with stocks as (
    select d.cod_art, sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
      from kardex_d d
     where d.estado <> '9'
       and trunc(d.fch_transac) <= last_day(to_date(:p_ano || :p_mes, 'yyyymm'))
       and d.cod_art in ('AGM-LN2', '0272220733', '8600453-DR')
    having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
     group by d.cod_art
    )
select a.cod_art, a.descripcion, a.cta, a.linea, s.stock_a_fecha
  from pcarticul a
       join stocks s on a.cod_art = s.cod_art;

select last_day(to_date(:p_ano || :p_mes, 'yyyymm')) from dual;


select *
  from pcart_precios
 where cod_art = '8600453-DR'
   and cod_costo = '03';

select *
  from pcart_precios_hist
 where ano = 2025
   and mes = 8
   and cod_costo = '03'
   and cod_art = '8600453-DR';

select *
  from pcart_precios_hist
 where ano = 2025
   and mes = 8
   and cod_costo = '03'
   and cod_art = '8600453-DR';

select *
  from paramin
 where ano_costeo = 2025
   and mes_costeo = 9;

select i.cod_art
     , sum(round(decode(d.moneda, 'S', nvl(i.neto, 0), 'D', nvl(i.neto, 0) * d.import_cam),
                 2)) as total_soles
     , sum(round(decode(d.moneda, 'D', nvl(i.neto, 0), 'S', nvl(i.neto, 0) / d.import_cam),
                 2)) as total_dolares
  from docuvent d
       join itemdocu i
            on (d.tipodoc = i.tipodoc
              and d.serie = i.serie
              and d.numero = i.numero)
       left join clientes c on d.cod_cliente = c.cod_cliente
       left join tablas_auxiliares x
                 on d.tipodoc = x.codigo
                   and x.tipo = '02'
       left join pcart_precios p
                 on i.cod_art = p.cod_art
                   and p.cod_costo = '04'
       left join tab_lineas l on i.cod_lin = l.linea
       left join tab_grupos g on l.grupo = g.grupo
       left join grupo_venta m on g.ind_vta1 = m.cod_grupo_venta
 where d.tipodoc in ('01', '03', '07')
   and d.estado <> '9'
   and d.fecha between to_date('01/11/2024', 'dd/mm/yyyy') and to_date('27/10/2025', 'dd/mm/yyyy')
   and i.cod_art in ('8600453-DR', 'AGM-LN2', '0272220733')
 group by i.cod_art;

select last_day(to_date(:p_anio || :p_mes, 'yyyymm')) from dual;

select add_months(to_date(:p_anio || :p_mes, 'yyyymm'), - :p_meses) from dual;

select trunc(to_date(:p_anio || lpad(:p_mes, 2, '0'), 'YYYYMM'), 'MM') from dual;

select trunc(add_months(:p_fecha_base, -11), 'MM') from dual;

select last_day(:p_fecha_base) from dual;

select *
  from rango_existencias
 where tipo = 'SMV'
 order by id_rango;

select to_date('11/04/2025', 'dd/mm/yyyy') from dual;

alter table rango_existencias
  add tipo varchar2(10);

alter table rango_existencias
  modify tipo varchar2(10) not null;

select a.cod_art, max(a.fecha) as fecha
  from tmp_moviart_dos a
 where a.fecha <= :p_fecha
   and a.motivo in ('6')
   and a.id = 'I'
 group by a.cod_art;

select *
  from tmp_moviart_dos
 where cod_art is null;

select meses, nvl(lead(meses) over (order by meses) - 1, 9999999) as hasta
  from rango_existencias
 where tipo = 'SMV'
 order by id_rango;

select months_between(sysdate, to_date('11/04/2025', 'dd/mm/yyyy')) from dual;

select round(months_between(sysdate, to_date('11/04/2025', 'dd/mm/yyyy')), 2) from dual;


select g.serie, g.numero, g.estado, to_char(g.fecha, 'DD/MM/YYYY') as fecha, g.cod_alm01
     , g.cod_alm02, g.observacion, g.numero_ref
  from solimat_g g
 where g.estado < 4
   and exists (
   select distinct -1
     from solimat_d d
    where g.serie = d.serie
      and g.numero = d.numero
      and d.saldo > 0
   )
   and nvl(cod_tipo_solimat, 'OTRO') = 'OTRO'
   and g.cod_alm01 in (
   select cod_alm
     from pr_usualma
    where cod_alm = g.cod_alm01 and usuario = user
   )
   and not exists (
   select 1
     from almacenes
    where nvl(tipo_alm, '0') in ('WMS')
      and (cod_alm = g.cod_alm01 or cod_alm = g.cod_alm02)
   )
 order by g.serie, g.numero desc;

select *
  from solimat_g
 where cod_alm01 = '48'
   and cod_alm02 = 'D5'
   and extract(year from fecha) = 2025;

select *
  from solimat_d
 where numero = '209512';

select *
  from pcarticul
 where cod_art = '01009BR';

select *
  from articul
 where cod_art = '01009BR';

select *
  from tab_lineas
 where linea = '938';

select *
  from tab_grupos
 where ind_vta1 = '4000';

  with stocks as (
    select d.cod_art
         , sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
      from kardex_d d
     where d.estado <> '9'
       and trunc(d.fch_transac) <= last_day(to_date(:p_anio || :p_mes, 'yyyymm'))
--              and d.cod_art in ('AGM-LN2', '0272220733', '8600453-DR')
    having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
     group by d.cod_art
    )
select a.cod_art, a.descripcion, a.cta, a.linea, s.stock_a_fecha
  from pcarticul a
       join stocks s on a.cod_art = s.cod_art
       join tab_lineas l on a.linea = l.linea
       join tab_grupos g on l.grupo = g.grupo
       join grupo_venta gv
            on g.ind_vta1 = gv.cod_grupo_venta
              and gv.cod_grupo_venta = '4000'; --> baterias

select * from grupo_venta;

create public synonym existencias for existencias;

select d.cod_art
     , sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
  from kardex_d d
 where d.estado <> '9'
   and trunc(d.fch_transac) <= last_day(to_date(:p_anio || :p_mes, 'yyyymm'))
   and d.cod_art = '295/80R22.5 AH31'
having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
 group by d.cod_art;

select d.cod_art
     , sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
  from kardex_d d
 where d.estado <> '9'
   and trunc(d.fch_transac) <= last_day(to_date(:p_anio || :p_mes, 'yyyymm'))
   and d.cod_art in ('ROLLO ZINC', 'ROLLO 8 PUG')
having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
 group by d.cod_art;

select d.cod_art
     , sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
  from kardex_d d
 where d.estado <> '9'
   and d.fch_transac <= sysdate
   and d.cod_art in ('ROLLO ZINC', 'ROLLO 8 PUG')
having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
 group by d.cod_art;


select *
  from view_existencias
 where ano = :p_ano
   and mes = :p_mes
   and cod_art in ('ROLLO ZINC', 'ROLLO 8 PUG');

  with antigua_vista as (
    -- temporal para cuadrar con antiguo reporte
    select a.ano
         , a.mes
         , c.cuenta
         , tpo.descripcion
         , a.cod_art
      from tmp_mastart_dos a
         , tab_sunat x
         , plancta c
         , cuenta_tipo_mercaderia mer
         , tipo_mercaderia tpo
     where x.tabla = '05'
       and x.codigo = a.cod_tpart
       and x.codigo <> '03'
       and c.cuenta = x.id
       and a.cta = mer.cod_cuenta(+)
       and mer.cod_tipo_merca = tpo.cod_tipo_merca(+)
       and c.cuenta = '20'
       and a.ano = :p_anio
       and a.mes = :p_mes
     group by a.ano
            , a.mes
            , a.cta
            , c.cuenta
            , tpo.descripcion
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
     union
    select a.ano
         , a.mes
         , c.cuenta
         , decode(c.cuenta, '23', 'PRODUCTOS FABRICADOS', '25', 'REPUESTOS',
                  c.descripcion) as descripcion
         , a.cod_art
      from tmp_mastart_dos a
         , tab_sunat x
         , plancta c
     where x.tabla = '05'
       and x.codigo = a.cod_tpart
       and x.codigo <> '03'
       and c.cuenta = x.id
       and c.cuenta != '20'
       and a.ano = :p_anio
       and a.mes = :p_mes
     group by a.ano
            , a.mes
            , c.cuenta
            , decode(c.cuenta, '23', 'PRODUCTOS FABRICADOS', '25', 'REPUESTOS', c.descripcion)
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
     union
    select a.ano
         , a.mes
         , c.cuenta
         , decode(a.tp_art, 'M', 'MATERIAS PRIMAS', 'T', 'COMPONENTES',
                  c.descripcion) as descripcion
         , a.cod_art
      from tmp_mastart_dos a
         , tab_sunat x
         , plancta c
     where x.tabla = '05'
       and x.codigo = a.cod_tpart
       and x.codigo = '03'
       and c.cuenta = x.id
       and a.ano = :p_anio
       and a.mes = :p_mes
     group by a.ano
            , a.mes
            , c.cuenta
            , decode(a.tp_art, 'M', 'MATERIAS PRIMAS', 'T', 'COMPONENTES', c.descripcion)
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
    )
     , stocks as (
    select d.cod_art
         , sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
      from kardex_d d
     where d.estado <> '9'
       and d.fch_transac <= last_day(to_date(:p_anio || :p_mes, 'yyyymm'))
--              and d.cod_art in ('295/80R22.5 AH33', '295/80R22.5 AH31')
    having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
     group by d.cod_art
    )
     , detalle as (
    select a.cod_art, a.descripcion, a.cta, a.linea, s.stock_a_fecha
         , gv.descripcion as grupo_venta
      from pcarticul a
           join antigua_vista av on a.cod_art = av.cod_art
           left join stocks s on a.cod_art = s.cod_art
           left join tab_lineas l on a.linea = l.linea
           left join tab_grupos g on l.grupo = g.grupo
           left join grupo_venta gv on g.ind_vta1 = gv.cod_grupo_venta
    )
select sum(detalle.stock_a_fecha)
  from detalle;

-- promedio de ventas
select i.cod_art
     , d.tipodoc
     , i.cantidad as cantidad
     , round(decode(d.moneda, 'D', nvl(i.neto, 0), 'S', nvl(i.neto, 0) / d.import_cam),
             2) as total_dolares
  from docuvent d
       join itemdocu i
            on (d.tipodoc = i.tipodoc
              and d.serie = i.serie
              and d.numero = i.numero)
 where d.tipodoc in ('01', '03', '07')
   and d.estado <> '9'
   and d.fecha between to_date('01/04/2025', 'dd/mm/yyyy') and to_date('30/09/2025', 'dd/mm/yyyy')
   and i.cod_art = 'FS 1535-1 MLS';


  with antigua_vista as (
    -- temporal para cuadrar con antiguo reporte
    select a.ano
         , a.mes
         , c.cuenta
         , tpo.descripcion
         , a.cod_art
      from tmp_mastart_dos a
         , tab_sunat x
         , plancta c
         , cuenta_tipo_mercaderia mer
         , tipo_mercaderia tpo
     where x.tabla = '05'
       and x.codigo = a.cod_tpart
       and x.codigo <> '03'
       and c.cuenta = x.id
       and a.cta = mer.cod_cuenta(+)
       and mer.cod_tipo_merca = tpo.cod_tipo_merca(+)
       and c.cuenta = '20'
       and a.ano = :p_anio
       and a.mes = :p_mes
     group by a.ano
            , a.mes
            , a.cta
            , c.cuenta
            , tpo.descripcion
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
     union
    select a.ano
         , a.mes
         , c.cuenta
         , decode(c.cuenta, '23', 'PRODUCTOS FABRICADOS', '25', 'REPUESTOS',
                  c.descripcion) as descripcion
         , a.cod_art
      from tmp_mastart_dos a
         , tab_sunat x
         , plancta c
     where x.tabla = '05'
       and x.codigo = a.cod_tpart
       and x.codigo <> '03'
       and c.cuenta = x.id
       and c.cuenta != '20'
       and a.ano = :p_anio
       and a.mes = :p_mes
     group by a.ano
            , a.mes
            , c.cuenta
            , decode(c.cuenta, '23', 'PRODUCTOS FABRICADOS', '25', 'REPUESTOS', c.descripcion)
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
     union
    select a.ano
         , a.mes
         , c.cuenta
         , decode(a.tp_art, 'M', 'MATERIAS PRIMAS', 'T', 'COMPONENTES',
                  c.descripcion) as descripcion
         , a.cod_art
      from tmp_mastart_dos a
         , tab_sunat x
         , plancta c
     where x.tabla = '05'
       and x.codigo = a.cod_tpart
       and x.codigo = '03'
       and c.cuenta = x.id
       and a.ano = :p_anio
       and a.mes = :p_mes
     group by a.ano
            , a.mes
            , c.cuenta
            , decode(a.tp_art, 'M', 'MATERIAS PRIMAS', 'T', 'COMPONENTES', c.descripcion)
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
    )
     , stocks as (
    select d.cod_art
         , sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) as stock_a_fecha
      from kardex_d d
     where d.estado <> '9'
       and trunc(d.fch_transac) <= last_day(to_date(:p_anio || :p_mes, 'yyyymm'))
--              and d.cod_art in ('295/80R22.5 AH33', '295/80R22.5 AH31')
    having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
     group by d.cod_art
    )
select a.cod_art, a.descripcion, a.cta, a.linea, s.stock_a_fecha
     , gv.descripcion as grupo_venta
  from pcarticul a
       join antigua_vista av on a.cod_art = av.cod_art
       join stocks s on a.cod_art = s.cod_art
       left join tab_lineas l on a.linea = l.linea
       left join tab_grupos g on l.grupo = g.grupo
       left join grupo_venta gv on g.ind_vta1 = gv.cod_grupo_venta
 where a.cod_art = '290.2886';

select sysdate from dual;

select *
  from articul
 where cod_art = 'STR-7051 +LINE';

select *
  from histart
 where ano = 2025
   and mes = 9
   and cod_art = 'FSP 88146 MLS';

select *
  from pcart_precios_hist
 where ano = 2025
   and mes = 9
   and cod_costo = '03'
   and cod_art = 'FSP 88146 MLS';

