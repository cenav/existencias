create or replace package body consumo as

  subtype t_codart is varchar2(30);

  type t_ingresos is table of date index by t_codart;

  g_ing_prod t_ingresos;
  g_ing_transf t_ingresos;
  g_ing_compra t_ingresos;

  procedure carga_ingresos_prod(
    p_fecha_al date
  ) is
  begin
    for r in (
      select a.cod_art, max(a.fecha) as fecha
        from tmp_moviart_dos a
       where a.fecha <= p_fecha_al
         and a.motivo in ('1', '3', '8')
         and a.id = 'I'
         and a.cod_art is not null
         and a.fecha is not null
       group by a.cod_art
      )
    loop
      g_ing_prod(r.cod_art) := r.fecha;
    end loop;
  end;

  function ingreso_prod(
    p_articulo varchar2
  ) return date is
    l_fecha date;
  begin
    if g_ing_prod.exists (p_articulo
      ) then
      l_fecha := g_ing_prod(p_articulo);
    else
      l_fecha := null;
    end if;

    return l_fecha;
  end;

  procedure carga_ingresos_transf(
    p_fecha_al date
  ) is
  begin
    for r in (
      select a.cod_art, max(a.fecha) as fecha
        from tmp_moviart_dos a
       where a.fecha <= p_fecha_al
         and a.motivo in ('6')
         and a.id = 'I'
         and a.cod_art is not null
         and a.fecha is not null
       group by a.cod_art
      )
    loop
      g_ing_transf(r.cod_art) := r.fecha;
    end loop;
  end;


  function ingreso_transf(
    p_articulo varchar2
  ) return date is
    l_fecha date;
  begin
    if g_ing_transf.exists (p_articulo
      ) then
      l_fecha := g_ing_transf(p_articulo);
    else
      l_fecha := null;
    end if;

    return l_fecha;
  end;


  procedure carga_ingresos_compra(
    p_fecha_al date
  ) is
  begin
    for r in (
      select cod_art, max(fch_transac) as fecha
        from kardex_d
       where trunc(fch_transac) <= p_fecha_al
         and tp_transac = '11'
       group by cod_art
      )
    loop
      g_ing_compra(r.cod_art) := r.fecha;
    end loop;
  end;

  function ingreso_compra(
    p_articulo varchar2
  ) return date is
    l_fecha date;
  begin
    if g_ing_compra.exists (p_articulo
      ) then
      l_fecha := g_ing_compra(p_articulo);
    else
      l_fecha := null;
    end if;

    return l_fecha;
  end;

  procedure carga_ingresos(
    p_fecha_al date
  ) is
  begin
    carga_ingresos_prod(p_fecha_al);
    carga_ingresos_transf(p_fecha_al);
    carga_ingresos_compra(p_fecha_al);
  end;

  function ultima_compra(
    p_articulo varchar2
  ) return date is
    l_ultima_compra date;
  begin
    l_ultima_compra := ingreso_prod(p_articulo);

    if l_ultima_compra is null then
      l_ultima_compra := ingreso_transf(p_articulo);
    end if;

    if l_ultima_compra is null then
      l_ultima_compra := ingreso_compra(p_articulo);
    end if;

    if l_ultima_compra is null then
      l_ultima_compra := to_date('01/01/2000', 'dd/mm/yyyy');
    end if;

    return l_ultima_compra;
  end;

end consumo;
