  with antigua_vista as (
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
     group by a.ano
            , a.mes
            , c.cuenta
            , decode(a.tp_art, 'M', 'MATERIAS PRIMAS', 'T', 'COMPONENTES', c.descripcion)
            , a.cod_art
    having sum(round(a.canti * a.cosol, 4)) <> 0
    )
select *
  from antigua_vista av
 where av.ano = 2025
   and av.mes = 8;


  select * from plancta
   where cuenta = '20';

