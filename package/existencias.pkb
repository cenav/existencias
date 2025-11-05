create or replace package body existencias as
  subtype t_codart is varchar2(30);

  type t_costeo is record (
    anio pls_integer,
    mes  pls_integer
  );

  type t_costos is table of number index by t_codart;
  type t_prom_ventas is table of number index by t_codart;
  type t_ultimas_ventas is table of date index by t_codart;
  type t_rangos is table of number index by pls_integer;

  g_costos t_costos;
  g_prom_ventas t_prom_ventas;
  g_ultimas_ventas t_ultimas_ventas;

  function fecha_base(
    p_anio pls_integer
  , p_mes  pls_integer
  ) return date is
  begin
    return trunc(to_date(p_anio || lpad(p_mes, 2, '0'), 'YYYYMM'), 'MM');
  end;

  function fecha_ini(
    p_anio           pls_integer
  , p_mes            pls_integer
  , p_meses_prom_vta pls_integer
  ) return date is
  begin
    return trunc(add_months(fecha_base(p_anio, p_mes), - (p_meses_prom_vta - 1)), 'MM');
  end;

  function fecha_fin(
    p_anio pls_integer
  , p_mes  pls_integer
  ) return date is
  begin
    return last_day(fecha_base(p_anio, p_mes));
  end;

  procedure carga_prom_venta(
    p_anio           pls_integer
  , p_mes            pls_integer
  , p_moneda         varchar2
  , p_meses_prom_vta pls_integer
  ) is
    l_fecha_ini date;
    l_fecha_fin date;
  begin
    l_fecha_ini := fecha_ini(p_anio, p_mes, p_meses_prom_vta);
    l_fecha_fin := fecha_fin(p_anio, p_mes);

    for r in (
      select i.cod_art, sum(i.cantidad) as cantidad
           , sum(round(decode(d.moneda, 'S', nvl(i.neto, 0), 'D', nvl(i.neto, 0) * d.import_cam),
                       2)) as tot_sol
           , sum(round(decode(d.moneda, 'D', nvl(i.neto, 0), 'S', nvl(i.neto, 0) / d.import_cam),
                       2)) as tot_dol
        from docuvent d
             join itemdocu i
                  on (d.tipodoc = i.tipodoc
                    and d.serie = i.serie
                    and d.numero = i.numero)
       where d.tipodoc in ('01', '03', '07')
         and d.estado <> '9'
         and d.fecha between l_fecha_ini and l_fecha_fin
       group by i.cod_art
      )
    loop
      g_prom_ventas(r.cod_art) :=
          nullif(
              greatest(
                  round(case p_moneda
                          when 'D' then r.tot_dol
                          when 'S' then r.tot_sol
                          else r.tot_dol
                        end / p_meses_prom_vta, 2)
                , 0)
            , 0);
    end loop;
  end;

  function prom_venta(
    p_articulo varchar2
  ) return number is
    l_prom_venta number := 0;
  begin
    if g_prom_ventas.exists (p_articulo
      ) then
      l_prom_venta := g_prom_ventas(p_articulo);
    else
      l_prom_venta := null;
    end if;

    return l_prom_venta;
  end;

  procedure carga_ultima_venta is
  begin
    for r in (
      select i.cod_art, max(d.fecha) as fecha
        from docuvent d
           , itemdocu i
       where d.tipodoc = i.tipodoc
         and d.serie = i.serie
         and d.numero = i.numero
         and d.tipodoc != '9'
       group by i.cod_art
      )
    loop
      g_ultimas_ventas(r.cod_art) := r.fecha;
    end loop;
  end;


  function ultima_venta(
    p_articulo varchar2
  ) return date is
    l_ultima_venta date;
  begin
    if g_ultimas_ventas.exists (p_articulo
      ) then
      l_ultima_venta := g_ultimas_ventas(p_articulo);
    else
      l_ultima_venta := null;
    end if;

    return l_ultima_venta;
  end;


  function existe_costeo(
    p_anio  pls_integer
  , p_mes   pls_integer
  , p_costo varchar2
  ) return boolean is
    l_count pls_integer;
  begin
    select count(*)
      into l_count
      from pcart_precios_hist
     where ano = p_anio
       and mes = p_mes
       and cod_costo = p_costo;

    return l_count > 0;
  end;

  function costeo_actual
    return t_costeo is
    l_costeo t_costeo;
  begin
    select ano_costeo, mes_costeo
      into l_costeo.anio, l_costeo.mes
      from paramin;

    return l_costeo;
  exception
    when no_data_found then
      raise_application_error(-20001, 'No existe costeo actual');
  end;

  function mes_costeo(
    p_anio  pls_integer
  , p_mes   pls_integer
  , p_costo varchar2
  ) return t_costeo is
    l_costeo_proceso t_costeo;
  begin
    if existe_costeo(p_anio, p_mes, p_costo) then
      l_costeo_proceso.anio := p_anio;
      l_costeo_proceso.mes := p_mes;
    else
      l_costeo_proceso := costeo_actual();
    end if;

    return l_costeo_proceso;
  end;

  procedure carga_costos(
    p_anio  pls_integer
  , p_mes   pls_integer
  , p_costo varchar2
  ) is
    l_costeo t_costeo;
  begin
    l_costeo := mes_costeo(p_anio, p_mes, p_costo);

    for r in (
      select cod_art, costo
        from pcart_precios_hist
       where ano = l_costeo.anio
         and mes = l_costeo.mes
         and cod_costo = p_costo
      )
    loop
      g_costos(r.cod_art) := r.costo;
    end loop;
  end;

  function costo(
    p_articulo varchar2
  ) return number is
    l_costo number := 0;
  begin
    if g_costos.exists (p_articulo
      ) then
      l_costo := g_costos(p_articulo);
    else
      l_costo := null;
    end if;

    return l_costo;
  end;

  function rangos(
    p_stock_total number
  , p_prom_venta  number
  , p_tipo        varchar2
  ) return t_rangos is
    l_rangos         t_rangos;
    l_stock_restante number := p_stock_total;
    l_consumo_rango  number;
  begin
    for r in (
      select id_rango, meses, descripcion
        from rango_existencias
       where tipo = p_tipo
       order by id_rango
      )
    loop
      l_consumo_rango := p_prom_venta * r.meses;
      if l_stock_restante >= l_consumo_rango then
        l_rangos(l_rangos.count + 1) := l_consumo_rango;
        l_stock_restante := l_stock_restante - l_consumo_rango;
      else
        l_rangos(l_rangos.count + 1) := l_stock_restante;
        l_stock_restante := 0;
      end if;
    end loop;

    return l_rangos;
  end;

  function rango(
    p_rango t_rangos
  , p_index pls_integer
  ) return number is
    l_importe number := 0;
  begin
    if p_rango.exists (p_index
      ) then
      l_importe := p_rango(p_index);
    else
      l_importe := null;
    end if;

    return l_importe;
  end;

  function rangos_sin_mov_vta(
    p_anio           pls_integer
  , p_mes            pls_integer
  , p_stock_total    number
  , p_fch_ult_compra date
  , p_tipo           varchar2
  ) return t_rangos is
    l_rangos           t_rangos;
    l_meses_antiguedad number := 0;
  begin
    l_meses_antiguedad := round(months_between(fecha_fin(p_anio, p_mes), p_fch_ult_compra), 2);

    for r in (
      select meses as desde
           , nvl(lead(meses) over (order by meses) - 1, 9999999) as hasta
        from rango_existencias
       where tipo = p_tipo
       order by id_rango
      )
    loop
      if l_meses_antiguedad between r.desde and r.hasta then
        l_rangos(l_rangos.count + 1) := p_stock_total;
      else
        l_rangos(l_rangos.count + 1) := null;
      end if;
    end loop;

    return l_rangos;
  end;

  function total_rangos(
    p_rango t_rangos
  ) return number is
    l_importe number := 0;
  begin
    for i in 1 .. p_rango.count loop
      l_importe := l_importe + nvl(p_rango(i), 0);
    end loop;

    return l_importe;
  end;

  function procesa_filas(
    p_anio pls_integer
  , p_mes  pls_integer
  ) return t_reporte is
    l_reporte    t_reporte;
    l_rangos_cmv t_rangos;
    l_rangos_smv t_rangos;
  begin

    for r in (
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
             and a.ano = p_anio
             and a.mes = p_mes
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
             and a.ano = p_anio
             and a.mes = p_mes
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
             and a.ano = p_anio
             and a.mes = p_mes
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
             and trunc(d.fch_transac) <= last_day(to_date(p_anio || p_mes, 'yyyymm'))
--              and d.cod_art in ('295/80R22.5 AH33', '295/80R22.5 AH31')
          having sum(decode(d.ing_sal, 'S', (d.cantidad * -1), d.cantidad)) > 0
           group by d.cod_art
          )
      select a.cod_art, av.descripcion, a.cta, a.linea, s.stock_a_fecha
           , gv.descripcion as grupo_venta
        from pcarticul a
             join antigua_vista av on a.cod_art = av.cod_art
             join stocks s on a.cod_art = s.cod_art
             left join tab_lineas l on a.linea = l.linea
             left join tab_grupos g on l.grupo = g.grupo
             left join grupo_venta gv on g.ind_vta1 = gv.cod_grupo_venta
--                     and gv.cod_grupo_venta = '4000' --> baterias
      )
    loop
      l_reporte(l_reporte.count + 1).cuenta := r.cta;
      l_reporte(l_reporte.count).descripcion := r.descripcion;
      l_reporte(l_reporte.count).grupo := r.grupo_venta;
      l_reporte(l_reporte.count).articulo := r.cod_art;
      l_reporte(l_reporte.count).linea := r.linea;
      l_reporte(l_reporte.count).stock := r.stock_a_fecha;
      l_reporte(l_reporte.count).costo_sol := 0;
      l_reporte(l_reporte.count).costo_dol := costo(r.cod_art);
      l_reporte(l_reporte.count).stock_val := round(r.stock_a_fecha * costo(r.cod_art), 2);
      l_reporte(l_reporte.count).ultima_compra := consumo.ultima_compra(r.cod_art);
      l_reporte(l_reporte.count).ultima_venta := ultima_venta(r.cod_art);
      l_reporte(l_reporte.count).prom_venta := prom_venta(r.cod_art);
      if prom_venta(r.cod_art) is not null then
        -- con movimiento de venta
        l_rangos_cmv := rangos(l_reporte(l_reporte.count).stock_val, prom_venta(r.cod_art), 'CMV');
        l_reporte(l_reporte.count).rango_1 := rango(l_rangos_cmv, 1);
        l_reporte(l_reporte.count).rango_2 := rango(l_rangos_cmv, 2);
        l_reporte(l_reporte.count).rango_3 := rango(l_rangos_cmv, 3);
        l_reporte(l_reporte.count).rango_4 := rango(l_rangos_cmv, 4);
        l_reporte(l_reporte.count).rango_5 := rango(l_rangos_cmv, 5);
        l_reporte(l_reporte.count).rango_6 := rango(l_rangos_cmv, 6);
        l_reporte(l_reporte.count).rango_7 := rango(l_rangos_cmv, 7);
        l_rangos_smv.delete;
      else
        -- sin movimiento de venta
        l_rangos_smv :=
            rangos_sin_mov_vta(
                p_anio
              , p_mes
              , l_reporte(l_reporte.count).stock_val
              , consumo.ultima_compra(r.cod_art)
              , 'SMV'
            );
        l_reporte(l_reporte.count).rango_sm_1 := rango(l_rangos_smv, 1);
        l_reporte(l_reporte.count).rango_sm_2 := rango(l_rangos_smv, 2);
        l_reporte(l_reporte.count).rango_sm_3 := rango(l_rangos_smv, 3);
        l_rangos_cmv.delete;
      end if;
      l_reporte(l_reporte.count).total := total_rangos(l_rangos_cmv) + total_rangos(l_rangos_smv);
    end loop;

    return l_reporte;
  end;

  function anticuamiento(
    p_anio           pls_integer
  , p_mes            pls_integer
  , p_moneda         varchar2
  , p_meses_prom_vta pls_integer
  , p_costo          varchar2
  ) return t_reporte is
    l_reporte t_reporte;
  begin
    carga_costos(p_anio, p_mes, p_costo);
    carga_prom_venta(p_anio, p_mes, p_moneda, p_meses_prom_vta);
    carga_ultima_venta();
    consumo.carga_ingresos(fecha_fin(p_anio, p_mes));
    l_reporte := procesa_filas(p_anio, p_mes);

    return l_reporte;
  end;

end existencias;
