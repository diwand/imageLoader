import abilityTest from './Ability.test';
import FileCacheTest from './FileCacheTest.test';
import MemoryLruCacheTest from './MemoryCacheTest.test';

export default function testsuite() {
  abilityTest();
  MemoryLruCacheTest()
  FileCacheTest()
}