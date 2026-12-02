import { createContext, useContext, useEffect, useState, ReactNode } from 'react';

export type Route =
  | { name: 'home' }
  | { name: 'login' }
  | { name: 'register' }
  | { name: 'about' }
  | { name: 'features' }
  | { name: 'contact' }
  | { name: 'dashboard' }
  | { name: 'profile' }
  | { name: 'messages' }
  | { name: 'admin' }
  | { name: 'withdraw' }
  | { name: 'deposit' };

type RouterContextType = {
  route: Route;
  navigate: (route: Route) => void;
};

const RouterContext = createContext<RouterContextType | null>(null);

function parseHash(): Route {
  const hash = window.location.hash.replace('#/', '').replace('#', '');
  switch (hash) {
    case 'login': return { name: 'login' };
    case 'register': return { name: 'register' };
    case 'about': return { name: 'about' };
    case 'features': return { name: 'features' };
    case 'contact': return { name: 'contact' };
    case 'dashboard': return { name: 'dashboard' };
    case 'profile': return { name: 'profile' };
    case 'messages': return { name: 'messages' };
    case 'admin': return { name: 'admin' };
    case 'withdraw': return { name: 'withdraw' };
    case 'deposit': return { name: 'deposit' };
    default: return { name: 'home' };
  }
}

function routeToHash(route: Route): string {
  return `#/${route.name}`;
}

export function RouterProvider({ children }: { children: ReactNode }) {
  const [route, setRoute] = useState<Route>(parseHash());

  useEffect(() => {
    const onHashChange = () => setRoute(parseHash());
    window.addEventListener('hashchange', onHashChange);
    return () => window.removeEventListener('hashchange', onHashChange);
  }, []);

  const navigate = (newRoute: Route) => {
    window.location.hash = routeToHash(newRoute);
    setRoute(newRoute);
    window.scrollTo(0, 0);
  };

  return (
    <RouterContext.Provider value={{ route, navigate }}>
      {children}
    </RouterContext.Provider>
  );
}

export function useRouter() {
  const ctx = useContext(RouterContext);
  if (!ctx) throw new Error('useRouter must be used within RouterProvider');
  return ctx;
}
